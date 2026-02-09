#plot "<(sed -n '1,10p; 14,15p; 20p; 26p; 32p' ./time_B3A2C0.dat)" using 9 t word(labels, 9),  \

set terminal postscript color size 15,6 font "Helvetica, 20" enhanced 
set ytics
set grid ytics
set style data histograms
set style histogram rowstacked
set style fill solid border -1
set datafile separator ";"

set boxwidth 0.75
set grid ytics
set yrange [0:20]
set xrange [0:15]
set key top left box Left reverse maxrows 2
set key height 0.75
#set key invert

labels = "'None' \
         'Pack A_c' \
         'Copy B_r' \
         'Stream A_r' \
         'Stream B_r' \
         'Stream C' \
         'Arithm'"

set xlabel font ",22" "Micro-kernel dimensions (M_r x N_r)"
set ylabel font ",22" "Time (s)"

set title "Arithmetic and memory costs for layer #63 of ResNet50V1 using BDC"
set output './plots/time_split_convdirect.eps'
plot "./data/convdirect-kernels.csv" using 7 t word(labels, 7) linecolor rgb "#9051C2", \
                               '' using 6 t word(labels, 6)  linecolor rgb "#379772", \
                               '' using 5 t word(labels, 5)  linecolor rgb "#3EC6EA",\
                               '' using 4 t word(labels, 4)  linecolor rgb "#EAA13E",\
                               '' using 3 t word(labels, 3)  linecolor rgb "#E7E733",\
                               '' using 2:xtic(1) t word(labels, 2) linecolor rgb "#337CE7"\

labels = "'None' \
         'Im2row' \
         'Pack B_c' \
         'Pack A_c' \
         'Copy B_r' \
         'Stream A_r' \
         'Stream B_r' \
         'Stream C' \
         'Arithm'"
	 
set title "Arithmetic and memory costs for layer #63 of ResNet50V1 using LOW"
set output './plots/time_split_im2row.eps'
plot "./data/im2row_gemm-kernels.csv" using 9 t word(labels, 9) linecolor rgb "#9051C2", \
                                '' using 8 t word(labels, 8) linecolor rgb "#379772",\
                                '' using 7 t word(labels, 7) linecolor rgb "#3EC6EA",\
                                '' using 6 t word(labels, 6) linecolor rgb "#EAA13E",\
                                '' using 5 t word(labels, 5) linecolor rgb "#E7E733",\
                                '' using 4 t word(labels, 4) linecolor rgb "#337CE7",\
                                '' using 3 t word(labels, 3) linecolor rgb "#E74933",\
				'' using 2:xtic(1) t word(labels, 2) linecolor rgb "#272121"
