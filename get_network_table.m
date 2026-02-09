function [nl, table] = get_network_table(network_name)

    switch network_name
        case 'resnet50v1'
            [nl, table] = table_resnet50v1();
        
	case 'vgg9'
            [nl, table] = table_vgg9();
        
	case 'resnet18'
            [nl, table] = table_resnet18();

        case 'mobilenetv1'
            [nl, table] = table_mobilenetv1();

        case 'vgg16'
            [nl, table] = table_vgg16();

        otherwise
            error('Unknown network name.');
    end

end
