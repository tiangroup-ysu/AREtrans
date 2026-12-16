readele='0'
rle="1e-6"
rre="1e-8"
alpha="0.1"
beta="0.00"
pop="2"
vgincm=$(echo "-0.85 * (1-$alpha)  * 8065.5414" | bc -l)
getMathop shiftabs.dat shiftabsaa.dat 1 '+' "$vgincm"
getMathop shiftemi.dat shiftemiee.dat 1 '+' "$vgincm"
sed "s/FFFFF/${pop}/g;s/RRRRR/${readele}/g;s/AAAAA/${rle}/g; s/BBBBB/${rre}/g;s/CCCCC/${alpha}/g; s/DDDDD/${beta}/g" job.inp > jobnew.inp
AREtrans jobnew.inp

gnuplot plot_g0.gp
