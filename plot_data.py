import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
import matplotlib.colors as mcolors
import seaborn as sns
import csv


from IPython import display
from io import StringIO
plt.rcParams['figure.figsize'] = [15, 5.27]
#plt.rcParams['figure.dpi'] = 300 # 200 e.g. is really fine, but slower
# configure type 
#sns.set_context('paper')
pd.set_option('display.float_format', '{:.2E}'.format)

# Configure 
# save data 
save_pdf = True
size = 30
bar_width = 0.7

# Open the file 
all_data_time = pd.read_csv('data/test_1.csv', sep=';')

print("Dataframe :\n")
print(all_data_time)

all_transfers_data = all_data_time.iloc[:, [0, 2, 3, 4, 5, 6, 7, 8, 9, 10]]
all_transfers_data.set_index('Layer').plot(kind='bar', width = bar_width)

# Select the columns for plot
ax = plt.gca()
# config the axis
ax.grid(color='black', axis='y', linestyle='--', zorder=1, linewidth=1.1)
ax.tick_params(axis='x', labelsize=size-15, rotation=45)
ax.tick_params(axis='y', labelsize=size-10, rotation=0)
ax.set_ylabel("Time(s)", fontsize = size - 10)
ax.set_xlabel("Layers", fontsize  = size - 10)
ax.legend(fontsize=size-20, loc='upper left')


plt.savefig('test_1_plot.pdf', dpi = 300, bbox_inches='tight')



# group transfers no include im2row 
total_tranfers_time = all_data_time.iloc[:, [3, 4, 5, 6, 7, 8, 9]].sum(axis=1)
all_data_time['Transfers_time'] = total_tranfers_time


plt.figure()
group_transfers_data = all_data_time.iloc[:, [0, 2, 10, 11]]

print("Dataframe :\n")
print(group_transfers_data)

group_transfers_data.set_index('Layer').plot(kind='bar', width = bar_width, edgecolor='black', linewidth = 1 )

# Select the columns for plot
ax_2 = plt.gca()
# config the axis
ax_2.grid(color='black', axis='y', linestyle='--', zorder=1, linewidth=1.1)
ax_2.tick_params(axis='x', labelsize=size-15, rotation=45)
ax_2.tick_params(axis='y', labelsize=size-10, rotation=0)
ax_2.set_ylabel("Time(s)", fontsize = size - 10)
ax_2.set_xlabel("Layers", fontsize  = size - 10)
ax_2.legend(fontsize=size-13, loc='upper left')


plt.savefig('test_1_plot_total.pdf',dpi = 300, bbox_inches='tight')



print("Dataframe :\n")
print(all_data_time)



#plt.show()



