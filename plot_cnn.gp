set terminal postscript color size 30,10 font "Helvetica, 32" enhanced 
set ytics
set grid ytics
set style data histograms
set style histogram cluster gap 1
set style fill solid border -1
set datafile separator ";"

# bars with 
set grid ytics

set xlabel font ",30" "#Layer ID"
set ylabel font ",30" "Time (s)"
set key top right reverse box Left maxrows 2
#set key box
#set key Right
set key height 0.5
set key width 0.7


set style histogram

set key font ",24"

set boxwidth 1

set bmargin 4
set xtics rotate by 40 right
set xtics font ", 20"
set xtics  100



set xrange[0:16]
set yrange [0:20]
set output "./plots/best_resnet_1.eps"
set title "Execution time for ResNet50 (v1.5)"
plot '<(head -16 ./data/cnn_resnet.csv)' using 2:xtic(1) t "BDC + NOV" linecolor rgb "#2D85F5", \
                            '' using 3 title "LOW + NOV" linecolor rgb "#FF8700", \
			    '' using 4 title "BDC + OVD" linecolor rgb "#C5DCFA", \
			    '' using 5 title "LOW + OVD" linecolor rgb "#FAD5AA"\

set xrange[-1:15]
set yrange [0:20]
set output "./plots/best_resnet_2.eps"
set title "Execution time for ResNet50 (v1.5)"
plot '<(head -31 ./data/cnn_resnet.csv | tail -15)' using 2:xtic(1) t "BDC + NOV" linecolor rgb "#2D85F5", \
                            '' using 3 title "LOW + NOV" linecolor rgb "#FF8700", \
			    '' using 4 title "BDC + OVD" linecolor rgb "#C5DCFA", \
			    '' using 5 title "LOW + OVD" linecolor rgb "#FAD5AA"\

set xrange[-1:16]
set yrange [0:20]
set output "./plots/best_resnet_3.eps"
set title "Execution time for ResNet50 (v1.5)"
plot '<(tail -16 ./data/cnn_resnet.csv)' using 2:xtic(1) t "BDC + NOV" linecolor rgb "#2D85F5", \
                            '' using 3 title "LOW + NOV" linecolor rgb "#FF8700", \
			    '' using 4 title "BDC + OVD" linecolor rgb "#C5DCFA", \
			    '' using 5 title "LOW + OVD" linecolor rgb "#FAD5AA"\

set xrange[0:14]
set yrange [0:250]
set output "./plots/best_vgg16.eps"
set title "Execution time for VGG16"
plot 'data/cnn_vgg16.csv' using 2:xtic(1) t "BDC + NOV" linecolor rgb "#2D85F5", \
                            '' using 3 title "LOW + NOV" linecolor rgb "#FF8700", \
			    '' using 4 title "BDC + OVD" linecolor rgb "#C5DCFA", \
			    '' using 5 title "LOW + OVD" linecolor rgb "#FAD5AA"


#set yrange [0:860]
#set output "./plots/best_googlelenet.eps"
#set title "Execution time for GoogleLeNet"
#plot 'data/cnn_googlelenet.csv' using 2:xtic(1) t "BDC + NOV" linecolor rgb "#9051C2", \
#                            '' using 3 title "LOW + NOV" linecolor rgb "#FF4900", \
#			    '' using 4 title "BDC + OVD" linecolor rgb "#DDC2F2", \
#			    '' using 5 title "LOW + OVD" linecolor rgb "#FBB69A"
