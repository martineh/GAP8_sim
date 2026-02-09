import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
import matplotlib.colors as mcolors
import seaborn as sns
import csv

# Configure 
# save data 
save_pdf = True
size = 5
bar_width = 0.1

from IPython import display
from io import StringIO
plt.rcParams['figure.figsize'] = [15, 5.27]
#plt.rcParams['figure.dpi'] = 300 # 200 e.g. is really fine, but slower
# configure type 
#sns.set_context('paper')
pd.set_option('display.float_format', '{:.2E}'.format)

#Tests convgemm
# Open the file 
test_convgemm_data = pd.read_csv('data/test_convgemm.csv', sep=';')

print("Dataframe :\n")
print(test_convgemm_data)

#Dictionary for save get dataframes
sub_data_threads = {}

for layer in range(1,29):
    sub_data_threads = test_convgemm_data[test_convgemm_data['Layer'] == Layer]

print(sub_data_theads)

"""
df_layer_1 = sub_data_threads[1]
df_layer_2= sub_data_threads[2]
df_layer_3 = sub_data_threads[3]
df_layer_4 = sub_data_threads[4]
df_layer_5 = sub_data_threads[5]
df_layer_6 = sub_data_threads[6]
df_layer_7 = sub_data_threads[7]
df_layer_8 = sub_data_threads[8]
df_layer_9 = sub_data_threads[9]
df_layer_10 = sub_data_threads[10]
df_layer_11 = sub_data_threads[11]
df_layer_12 = sub_data_threads[12]
df_layer_13 = sub_data_threads[13]
df_layer_14 = sub_data_threads[14]
df_layer_15 = sub_data_threads[15]
df_layer_16 = sub_data_threads[16]
df_layer_17 = sub_data_threads[17]
df_layer_18 = sub_data_threads[18]
df_layer_19 = sub_data_threads[19]
df_layer_20 = sub_data_threads[20]
df_layer_21 = sub_data_threads[21]
df_layer_22 = sub_data_threads[22]
df_layer_23 = sub_data_threads[23]
df_layer_24 = sub_data_threads[24]
df_layer_25 = sub_data_threads[25]
df_layer_26 = sub_data_threads[26]
df_layer_27 = sub_data_threads[27]
df_layer_28 = sub_data_threads[28]
"""



"""

total_time_convgemm = test_convgemm_data.iloc[ : ,[ 0, 14] ]
total_time_convgemm.set_index('Layer').plot(kind='bar', width = bar_width)

print("Dataframe :\n")
print(total_time_convgemm)


# Select the columns for plot
ax = plt.gca()
# config the axis
ax.grid(color='black', axis='y', linestyle='--', zorder=1, linewidth=1.1)
ax.tick_params(axis='x', labelsize=size-15, rotation=45)
ax.tick_params(axis='y', labelsize=size-10, rotation=0)
ax.set_ylabel("Time(s)", fontsize = size - 10)
ax.set_xlabel("Layers", fontsize  = size - 10)
ax.legend(fontsize=size-20, loc='upper left')


if save_pdf:
    plt.savefig('test_1_plot.pdf', dpi = 300, bbox_inches='tight')
else:
    print("Pdf is not generate")

"""






