function [ nl, table ] = table_mobilenetv1( );
nl    = 27;

table = [
%l	kn	wo	ho	t	kh	kw	ci
1	32	224	224	1	3	3	3
2	32	112	112	1	3	3	32
3	64	112	112	1	1	1	32
4	64	56	56	1	3	3	64
5	128	56	56	1	1	1	128
6	128	56	56	1	3	3	128
7	128	56	56	1	1	1	128
8	128	28	28	1	3	3	128
9	256	28	28	1	1	1	128
10	256	28	28	1	3	3	256
11	256	28	28	1	1	1	256
12	256	14	14	1	3	3	256
13	512	14	14	1	1	1	256
14	512	14	14	1	3	3	512
15	512	14	14	1	1	1	512
16	512	14	14	1	3	3	512
17	512	14	14	1	1	1	512
18	512	14	14	1	3	3	512
19	512	14	14	1	1	1	512
20	512	14	14	1	3	3	512
21	512	14	14	1	1	1	512
22	512	14	14	1	3	3	512
23	512	14	14	1	1	1	512
24	512	7	7	1	3	3	512
25	1024	7	7	1	1	1	512
26	1024	7	7	1	3	3	646
27	1024	7	7	1	1	1	1024
];

%Warning: The layer 26 doesn't fit in Gap8 memory
%26	1024	7	7	7	3	3	1024
%29	1024	1000	1	7	1	1	1

%{
l: Layer number. This simply enumerates the layers in the network.

kn: Number of output channels or filters for the current layer.
    In the context of convolutional neural networks (CNNs), each filter produces one feature map.
    So, this number indicates how many feature maps or channels the output of the current layer will have.

wo and ho: Width and height of the output feature maps, respectively.
           These dimensions can change due to operations like convolution (especially with "valid" padding)
            or pooling.

t: The expansion factor used in the MobileNet architecture.
   In MobileNetV2, this is related to the "expand" phase in the inverted
   residual block where the number of channels is increased. However,
   in MobileNetV1, this would generally be 1 as MobileNetV1 doesn't employ the inverted residuals.

kh and kw: Kernel height and kernel width, respectively.
           These indicate the size of the convolutional filters used in the layer.
            For instance, a 3x3 kernel is very common in CNN architectures.

ci: Number of input channels for the current layer.
    This corresponds to the depth (i.e., number of channels or feature maps)
    of the input data or feature map being fed into this layer.


MobileNetV1 employs depthwise separable convolutions,
which split convolution into a depthwise convolution (where each input channel is convolved with its own set of filters)
and a pointwise convolution (a 1x1 convolution).
This significantly reduces computational cost compared to traditional convolutions.

- layers with a 3x3 kernel size might be the depthwise convolutional layers,
- followed by 1x1 layers which would be the pointwise convolutions.
%}
