reset

############################
# Terminal
############################
set terminal pdfcairo enhanced color size 5,7 font "Times New Roman,24"
set encoding utf8
set output "result3b.pdf"

set margins 4,2,3,1
############################
# General style
############################
set border lw 4
unset grid
set tics font "Times New Roman,24"
set xlabel font "Times New Roman,24"
set ylabel font "Times New Roman,24"

set mxtics 2
set mytics 2

set key font "Times New Roman,22"
set key spacing 1.1
set key samplen 2
set key at graph 0.96,0.96

set ylabel "{/Times-Italic G}  (arb. units)" offset 0.5,0
set xlabel "{/Times-Italic V_{b}}  (V)" offset 0,0.5
#set y2label "FC factors"
set dashtype 10 (30,18)



set arrow from -0.97,0 to -0.97,1.8 nohead dt 10 lw 2 lc rgb "#8491B4"
set arrow from -1.05,0 to -1.05,2.2 nohead dt 10 lw 2 lc rgb "#8491B4"
set arrow from -1.2,0 to -1.2,1.58 nohead dt 10 lw 2 lc rgb "#8491B4"
set arrow from -1.24,0 to -1.24,1.65 nohead dt 10 lw 2 lc rgb "#8491B4"


set arrow from -0.87,0 to -0.87,2.4 nohead dt 10 lw 2 lc rgb "#8491B4"
set label 6 "E_{H}"    at -0.81,2.1 font "Times New Roman,22" tc rgb "#8491B4"


stats 'G-V.dat' u 2 nooutput
scale =   STATS_max 
stats '../3_trans_lcm/G-V.dat' u 2 nooutput
scale2 =   STATS_max


set xrange [-1.75:-0.45]
set xtics -1.5,0.5,-0.5
set yrange [-0.1:2.8]
set ytics 0,5,222
set format y "%g"

#plot "../3_trans_lcm/G-V.dat" using 1:(($2/scale2)+1.4) w l lw 5 lc rgb "blue" title "TE-LCM",\
# "exp.dat"      u 1:($2/0.09384+0.7)  w p pt 7 ps 0.7 lc rgb "black" title "Exp." ,\
#"G-V.dat" using 1:(($2/scale)) w l lw 5 lc rgb "red" title "TE",\

plot  "exp.dat"      u 1:($2/0.09384+1.4)  w p pt 7 ps 0.7 lc rgb "black" title "Exp." ,\
"../3_trans_lcm/G-V.dat" using 1:(($2/scale2)+0.7) w l lw 5 lc rgb "blue" title "TE-LCM",\
"G-V.dat" using 1:(($2/scale)) w l lw 5 lc rgb "red" title "TE",\


