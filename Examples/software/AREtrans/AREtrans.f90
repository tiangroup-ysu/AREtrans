!===============================================================================
! AREtrans
! Analytical Rate-Equation Approach to Electron Transport
! in Weakly Coupled Molecular Junctions
!
! Authors:
!     Guangjun Tian
!     Bozong Yao
!
! Description:
!     Calculation of steady-state current, differential conductance,
!     and charge-state populations using an analytical solution of
!     the rate equations.
!
! Language: Fortran 2008
! Version:  1.0.0
!===============================================================================
program aretrans
    use iso_fortran_env, only: dp => real64, error_unit
    use ieee_arithmetic, only: ieee_is_finite, ieee_value, ieee_quiet_nan
    implicit none

    ! Retain the physical constants used in the original calculations.
    real(dp), parameter :: charge = 1.6021892e-19_dp     ! C
    real(dp), parameter :: planck = 6.62606876e-34_dp   ! J s
    real(dp), parameter :: wavenumbers_per_ev = 8065.54445_dp

    type :: settings
        character(1024) :: addition_file = '', removal_file = ''
        integer :: pot_drop = 0, read_electron = -1, ni = -1, nf = -1
        integer :: nb = 0, ng = 0
        real(dp) :: bias_min = 0, bias_max = 1, gate_min = 0, gate_max = 1
        real(dp) :: gamma_l = -1, gamma_r = -1, alpha = 0, beta = 0
    end type settings

    type :: spectrum
        logical :: lower_tail
        real(dp), allocatable :: energy(:), density(:), area(:)
    end type spectrum

    type(settings) :: cfg
    type(spectrum) :: addition, removal
    character(1024) :: input_path
    integer :: status

    call get_command_argument(1, input_path, status=status)
    if (status /= 0 .or. len_trim(input_path) == 0) call fail('Usage: aretrans INPUT_FILE')
    call read_settings(trim(input_path), cfg)
    call load_spectrum(trim(cfg%addition_file), .true., addition)
    call load_spectrum(trim(cfg%removal_file), .false., removal)
    call scan_voltages(cfg, addition, removal)

contains

    !> Report a fatal input or calculation error to the calling process.
    subroutine fail(message)
        character(*), intent(in) :: message

        write(error_unit, '(a)') 'AREtrans: ' // trim(message)
        error stop 1
    end subroutine fail

    !> Read the original case-sensitive tags in one pass and convert eV to Hz.
    subroutine read_settings(path, p)
        character(*), intent(in) :: path
        type(settings), intent(out) :: p
        character(2048) :: line, key, value
        integer :: unit, ios, sep, i
        logical :: has_alpha, has_beta

        has_alpha = .false.
        has_beta = .false.
        open(newunit=unit, file=path, status='old', action='read', iostat=ios)
        if (ios /= 0) call fail('Cannot open ' // path)
        do
            read(unit, '(a)', iostat=ios) line
            if (is_iostat_end(ios)) exit
            if (ios /= 0) call fail('Cannot read ' // path)
            do i = 1, len_trim(line)
                if (line(i:i) == achar(9)) line(i:i) = ' '
            end do
            sep = index(line, ':')
            if (sep == 0) cycle
            key = adjustl(line(:sep-1))
            value = adjustl(line(sep+1:))
            if (key /= 'File_N_Np1' .and. key /= 'File_Np1_N') then
                if (scan(value, '/,') == 1) call fail('Invalid value for ' // trim(key))
            end if
            select case (key)
            case ('File_N_Np1', 'File_Np1_N')
                if (value(1:1) == '"' .or. value(1:1) == "'") then
                    read(value, *, iostat=ios) line
                else
                    line = value(:index(value, ' ') - 1)
                end if
                if (len_trim(line) > len(p%addition_file)) call fail('Spectrum path too long')
                if (key == 'File_N_Np1') then
                    p%addition_file = line(:len(p%addition_file))
                else
                    p%removal_file = line(:len(p%removal_file))
                end if
            case ('PotDrop')
                read(value, *, iostat=ios) p%pot_drop
            case ('ReadElectron')
                read(value, *, iostat=ios) p%read_electron
            case ('N_i')
                read(value, *, iostat=ios) p%ni
            case ('N_f')
                read(value, *, iostat=ios) p%nf
            case ('VbNum')
                read(value, *, iostat=ios) p%nb
            case ('VgNum')
                read(value, *, iostat=ios) p%ng
            case ('VbMin')
                read(value, *, iostat=ios) p%bias_min
            case ('VbMax')
                read(value, *, iostat=ios) p%bias_max
            case ('VgMin')
                read(value, *, iostat=ios) p%gate_min
            case ('VgMax')
                read(value, *, iostat=ios) p%gate_max
            case ('RLE')
                read(value, *, iostat=ios) p%gamma_l
            case ('RRE')
                read(value, *, iostat=ios) p%gamma_r
            case ('ALPHA')
                read(value, *, iostat=ios) p%alpha
                has_alpha = .true.
            case ('BETA')
                read(value, *, iostat=ios) p%beta
                has_beta = .true.
            case default
                cycle
            end select
            if (ios /= 0) call fail('Invalid value for ' // trim(key))
        end do
        close(unit)

        if (p%addition_file == '' .or. p%removal_file == '') call fail('Specify both spectrum files')
        if (p%pot_drop /= 1 .and. p%pot_drop /= 2) call fail('PotDrop must be 1 or 2')
        if (p%read_electron < 0) call fail('Specify ReadElectron')
        if (p%read_electron == 0) then
            p%ni = 1
            p%nf = 1
        else
            if (p%ni < 0 .or. p%ni > 1) call fail('N_i must be 0 or 1')
            if (p%nf /= p%ni + 1) call fail('N_f must equal N_i + 1')
        end if
        if (.not. (has_alpha .and. has_beta)) call fail('Specify ALPHA and BETA')
        if (.not. all(ieee_is_finite([p%alpha, p%beta, p%gamma_l, p%gamma_r, &
            p%bias_min, p%bias_max, p%gate_min, p%gate_max]))) call fail('Nonfinite parameter')
        if (p%nb < 1 .or. p%ng < 1) call fail('VbNum and VgNum must be positive')
        if (p%nb > 1 .and. abs(p%bias_max - p%bias_min) <= 0) call fail('Zero bias step')
        if (min(p%gamma_l, p%gamma_r) < 0) call fail('Specify nonnegative RLE and RRE')
        p%gamma_l = p%gamma_l * (charge / planck)
        p%gamma_r = p%gamma_r * (charge / planck)
    end subroutine read_settings

    !> Read two DynaVib header lines and paired intensity data.
    !! Cache integrals from the lower edge for addition and upper edge for removal.
    subroutine load_spectrum(path, lower, s)
        character(*), intent(in) :: path
        logical, intent(in) :: lower
        type(spectrum), intent(out) :: s
        integer :: unit, ios, n, i
        real(dp) :: total
        real(dp), allocatable :: bins(:)
        character(2048) :: line

        open(newunit=unit, file=path, status='old', action='read', iostat=ios)
        if (ios /= 0) call fail('Cannot open ' // path)
        do i = 1, 2
            read(unit, '(a)', iostat=ios) line
            if (ios /= 0) call fail('Missing headers in ' // path)
        end do
        n = 0
        do
            read(unit, '(a)', iostat=ios) line
            if (is_iostat_end(ios)) exit
            if (ios /= 0) call fail('Cannot read ' // path)
            if (len_trim(line) > 0) n = n + 1
        end do
        rewind(unit)
        read(unit, *)
        read(unit, *)
        if (n < 2) call fail('Need at least two data points in ' // path)
        allocate(s%energy(n), s%density(n), s%area(n), bins(n-1))
        ! List-directed input can leave a field unchanged when a value is missing.
        s%energy = ieee_value(0.0_dp, ieee_quiet_nan)
        s%density = ieee_value(0.0_dp, ieee_quiet_nan)
        i = 0
        do while (i < n)
            read(unit, '(a)') line
            if (len_trim(line) == 0) cycle
            i = i + 1
            read(line, *, iostat=ios) s%energy(i), s%density(i)
            if (ios /= 0) call fail('Invalid data in ' // path)
        end do
        close(unit)
        if (.not. all(ieee_is_finite(s%energy)) .or. .not. all(ieee_is_finite(s%density))) &
            call fail('Nonfinite spectrum in ' // path)
        s%energy = s%energy / wavenumbers_per_ev
        if (s%energy(n) < s%energy(1)) then
            s%energy(:) = s%energy(n:1:-1)
            s%density(:) = s%density(n:1:-1)
        end if
        if (any(s%energy(2:) <= s%energy(:n-1))) call fail('Expected monotonic energies in ' // path)

        ! The constant scale factor on intensity cancels during normalization.
        s%density = s%density - minval(s%density)
        bins = 0.5_dp * (s%density(2:) + s%density(:n-1)) * (s%energy(2:) - s%energy(:n-1))
        s%lower_tail = lower
        if (lower) then
            s%area(1) = 0
            do i = 2, n
                s%area(i) = s%area(i-1) + bins(i-1)
            end do
            total = s%area(n)
        else
            s%area(n) = 0
            do i = n-1, 1, -1
                s%area(i) = s%area(i+1) + bins(i)
            end do
            total = s%area(1)
        end if
        if (total <= 0 .or. .not. ieee_is_finite(total)) call fail('Invalid spectral area in ' // path)
        s%density = s%density / total
        s%area = s%area / total
    end subroutine load_spectrum

    !> Integrate to the chemical potential (eV) using a linear density within each bin.
    pure real(dp) function weight(s, mu) result(w)
        type(spectrum), intent(in) :: s
        real(dp), intent(in) :: mu
        integer :: lo, hi, mid
        real(dp) :: fraction, rho

        lo = 1
        hi = size(s%energy)
        if (mu <= s%energy(lo)) then
            w = s%area(lo)
            return
        else if (mu >= s%energy(hi)) then
            w = s%area(hi)
            return
        end if
        do while (hi - lo > 1)
            mid = lo + (hi - lo) / 2
            if (s%energy(mid) <= mu) then
                lo = mid
            else
                hi = mid
            end if
        end do

        fraction = (mu - s%energy(lo)) / (s%energy(hi) - s%energy(lo))
        rho = (1 - fraction) * s%density(lo) + fraction * s%density(hi)
        if (s%lower_tail) then
            w = s%area(lo) + 0.5_dp * (rho + s%density(lo)) * (mu - s%energy(lo))
        else
            w = s%area(hi) + 0.5_dp * (rho + s%density(hi)) * (s%energy(hi) - mu)
        end if
        w = min(1.0_dp, max(0.0_dp, w))
    end function weight

    !> Solve the stationary two-state rate equation at one (bias, gate) pair in V.
    !! Return the left-contact current in A and the two charge-state probabilities.
    subroutine transport(p, add, rem, bias, gate, current, pn, pnp1)
        type(settings), intent(in) :: p
        type(spectrum), intent(in) :: add, rem
        real(dp), intent(in) :: bias, gate
        real(dp), intent(out) :: current, pn, pnp1
        real(dp) :: direction, mu_l, mu_r, in_l, in_r, out_l, out_r, total

        direction = merge(1.0_dp, -1.0_dp, p%pot_drop == 1)
        mu_l = p%beta * gate + direction * p%alpha * bias
        mu_r = p%beta * gate - direction * (1 - p%alpha) * bias

        in_l = (2 - p%ni) * p%gamma_l * weight(add, mu_l)
        in_r = (2 - p%ni) * p%gamma_r * weight(add, mu_r)
        out_l = p%nf * p%gamma_l * weight(rem, mu_l)
        out_r = p%nf * p%gamma_r * weight(rem, mu_r)
        total = (in_l + in_r) + (out_l + out_r)
        if (total <= 0) then
            write(error_unit, '(a,2es16.7)') 'All rates vanish at Vb, Vg = ', bias, gate
            call fail('Stationary populations are undetermined')
        end if
        pn = (out_l + out_r) / total
        pnp1 = (in_l + in_r) / total
        ! Eliminate the populations algebraically to cancel the same-lead terms.
        current = direction * charge * (in_l * out_r - in_r * out_l) / total
    end subroutine transport

    !> Stream one gate row at a time. Both voltage grids exclude the upper endpoint.
    subroutine scan_voltages(p, add, rem)
        type(settings), intent(in) :: p
        type(spectrum), intent(in) :: add, rem
        character(12), parameter :: names(4) = [character(12) :: 'I-V', 'G-V', 'Pop-N', 'Pop-Np1']
        integer :: i, k, imat, gmat, vb_unit, vg_unit, curves(4), zero(4)
        real(dp) :: db, dg, gate
        real(dp), allocatable :: bias(:), midpoint(:), current(:), conductance(:), pn(:), pnp1(:)
        logical :: no_gate

        allocate(bias(p%nb), midpoint(p%nb-1), current(p%nb), conductance(p%nb-1), pn(p%nb), pnp1(p%nb))
        db = (p%bias_max - p%bias_min) / p%nb
        dg = (p%gate_max - p%gate_min) / p%ng
        open(newunit=vb_unit, file='Vb.dat', status='replace')
        do i = 1, p%nb
            bias(i) = p%bias_min + (i-1) * db
            write(vb_unit, '(f12.6)') bias(i)
        end do
        close(vb_unit)
        midpoint = bias(:p%nb-1) + 0.5_dp * db

        open(newunit=vg_unit, file='Vg.dat', status='replace')
        open(newunit=imat, file='I-Mat.dat', status='replace')
        open(newunit=gmat, file='G-Mat.dat', status='replace')
        do i = 1, size(names)
            open(newunit=curves(i), file=trim(names(i)) // '.dat', status='replace')
            open(newunit=zero(i), file=trim(names(i)) // '-No-Gate.dat', status='replace')
        end do

        do k = 1, p%ng
            gate = p%gate_min + (k-1) * dg
            write(vg_unit, '(f12.6)') gate
            no_gate = abs(gate) <= 4 * epsilon(gate) * max(abs(p%gate_min), abs((k-1)*dg))
            do i = 1, p%nb
                call transport(p, add, rem, bias(i), gate, current(i), pn(i), pnp1(i))
            end do
            if (p%nb > 1) conductance = (current(2:) - current(:p%nb-1)) / db
            write(imat, '(*(e14.6))') current
            write(gmat, '(*(e14.6))') conductance
            call write_curve(curves(1), zero(1), gate, no_gate, bias, current)
            call write_curve(curves(2), zero(2), gate, no_gate, midpoint, conductance)
            call write_curve(curves(3), zero(3), gate, no_gate, bias, pn)
            call write_curve(curves(4), zero(4), gate, no_gate, bias, pnp1)
        end do
        close(vg_unit)
        close(imat)
        close(gmat)
        do i = 1, size(names)
            close(curves(i))
            close(zero(i))
        end do
    end subroutine scan_voltages

    !> Write one gate block and mirror the zero-gate data without a header.
    subroutine write_curve(unit, zero_unit, gate, no_gate, x, y)
        integer, intent(in) :: unit, zero_unit
        real(dp), intent(in) :: gate, x(:), y(:)
        logical, intent(in) :: no_gate
        integer :: i
        character(*), parameter :: fmt = '(f12.6,2x,e14.6)'

        write(unit, '(a,f12.6)') '# ', gate
        do i = 1, size(x)
            write(unit, fmt) x(i), y(i)
            if (no_gate) write(zero_unit, fmt) x(i), y(i)
        end do
        write(unit, '()')
    end subroutine write_curve
end program aretrans
