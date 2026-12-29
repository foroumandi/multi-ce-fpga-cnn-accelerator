
import numpy as np
import tensorflow as tf


# ============================================================
#                   CONFIGURATION
# ============================================================

# Fixed-point configuration
NUM_BITS = 8
FRACTIONAL_BITS = 3

# Input dimensions
INPUT_HEIGHT = 14
INPUT_WIDTH = 14
INPUT_CHANNELS = 10

# Convolution configurations
CONV1_KERNEL = (1, 1)
CONV1_STRIDE = 2
CONV1_OUTPUT_CHANNELS = 10

CONV2_KERNEL = (3, 3)
CONV2_STRIDE = 1
CONV2_OUTPUT_CHANNELS = 10

CONV3_KERNEL = (1, 1)
CONV3_STRIDE = 1
CONV3_OUTPUT_CHANNELS = 20

# Shortcut convolution
CONVSH_KERNEL = (1, 1)
CONVSH_STRIDE = 2
CONVSH_OUTPUT_CHANNELS = 20

# Expected residual output dimensions
OUTPUT_HEIGHT = 7
OUTPUT_WIDTH = 7
OUTPUT_CHANNELS = 20


# ============================================================
#                       FILE PATHS
# ============================================================

#  Input
INPUT_FILE = "input_to_conv.txt"

# Convolution 1
CONV1_WEIGHT_FILE = "conv_1_1_1_8_bit_weight.txt"
CONV1_BIAS_FILE = "conv_1_8bit_bias.mem"
  
# Convolution 2
CONV2_WEIGHT_FILE = "conv_2_weight.txt"
CONV2_BIAS_FILE = "conv_2_8bit_bias.mem"

# Convolution 3
CONV3_WEIGHT_FILE = "conv_3_1_1_weight.txt"
CONV3_BIAS_FILE = "conv_3_8bit_bias.mem"

# Shortcut convolution
CONVSH_WEIGHT_FILE = "conv_3_1_1_weight.txt"
CONVSH_BIAS_FILE = "conv_3_8bit_bias.mem"

# Output files
CONV1_OUTPUT_FILE = "conv1_output.txt"
CONV2_OUTPUT_FILE = "conv2_output.txt"
CONV3_OUTPUT_FILE = "conv3_output.txt"
CONVSH_OUTPUT_FILE = "convsh_output.txt"

FINAL_OUTPUT_FILE = "shortcut_addition_output.txt"



def hex_to_fixed_point(hex_value):

    value = int(
        hex_value.strip().replace("0x", "").replace("0X", ""),
        16
    )

    if value >= 2**(NUM_BITS - 1):
        value -= 2**NUM_BITS

    return value / (2**FRACTIONAL_BITS)


def float_to_fixed_point(value):

    scaled_value = int(
        np.trunc(value * (2**FRACTIONAL_BITS))
    )

    max_value = 2**(NUM_BITS - 1) - 1
    min_value = -(2**(NUM_BITS - 1))


    scaled_value = max(
        min_value,
        min(max_value, scaled_value)
    )

    return format(scaled_value & 0xFF, "02X")



def load_hex_data(file_path):

    data = []

    with open(file_path, "r") as f:

        for line in f:

            line = line.strip()

            if not line:
                continue

        

            if ":" in line:
                line = line.rsplit(":", 1)[1].strip()

            if line.lower().startswith("0x"):
                line = line[2:]

            if not line:
                continue

            data.append(hex_to_fixed_point(line))

    return np.array(data, dtype=np.float32)




def load_weights(file_path, shape):

    weights = load_hex_data(file_path)

    expected_size = int(np.prod(shape))

    if weights.size != expected_size:

        raise ValueError(
            f"{file_path}: expected {expected_size} values, "
            f"but found {weights.size}."
        )

    return weights.reshape(shape)


def load_bias(file_path):

    return load_hex_data(file_path)



def save_spatial_output(output, output_file):

    height, width, channels = output.shape

    with open(output_file, "w") as f:

      
      

        for channel in range(channels):

            for row in range(height):

                for col in range(width):

                    value = output[row, col, channel]

                    hex_value = float_to_fixed_point(value)

                    f.write(
                        f"Channel {channel}, Row {row}, "
                        f"Column {col}: 0x{hex_value}\n"
                    )

    print(f"Saved: {output_file}")



def reload_spatial_output(output_file, expected_shape):

    quantized_output = load_hex_data(output_file)

    height, width, channels = expected_shape

    expected_size = height * width * channels

    if quantized_output.size != expected_size:

        raise ValueError(
            f"{output_file}: expected {expected_size} values, "
            f"but found {quantized_output.size}."
        )


    quantized_output = quantized_output.reshape(
        (channels, height, width),
        order="C"
    )


    quantized_output = np.transpose(
        quantized_output,
        (1, 2, 0)
    )

    return quantized_output



def convolution_layer(
    input_data,
    weight_file,
    bias_file,
    kernel_size,
    stride,
    output_channels,
    output_file,
    layer_name,
    use_relu=True
):

    input_channels = input_data.shape[2]

 

    weight_shape = (
        kernel_size[0],
        kernel_size[1],
        input_channels,
        output_channels
    )

    weights = load_weights(
        weight_file,
        weight_shape
    )

    biases = load_bias(bias_file)

    if biases.size != output_channels:

        raise ValueError(
            f"{layer_name}: bias count does not match "
            f"the number of output channels."
        )

    input_tensor = tf.convert_to_tensor(
        np.expand_dims(input_data, axis=0),
        dtype=tf.float32
    )

    weight_tensor = tf.convert_to_tensor(
        weights,
        dtype=tf.float32
    )

    bias_tensor = tf.convert_to_tensor(
        biases,
        dtype=tf.float32
    )


    conv_output = tf.nn.conv2d(
        input_tensor,
        weight_tensor,
        strides=[1, stride, stride, 1],
        padding="SAME"
    )


    conv_output = tf.nn.bias_add(
        conv_output,
        bias_tensor
    )


    if use_relu:
        conv_output = tf.nn.relu(conv_output)


    output = conv_output.numpy()[0]

    print(
        f"\n{layer_name} output shape:",
        output.shape
    )


    save_spatial_output(
        output,
        output_file
    )


    quantized_output = reload_spatial_output(
        output_file,
        output.shape
    )

    print(
        f"{layer_name}: "
        f"Input shape = {input_data.shape}, "
        f"Output shape = {quantized_output.shape}"
    )

    return quantized_output



def add_and_relu(main_output, shortcut_output):

    if main_output.shape != shortcut_output.shape:

        raise ValueError(
            "Residual addition error: main-path and shortcut "
            "outputs have different dimensions. "
            f"Main path: {main_output.shape}, "
            f"Shortcut: {shortcut_output.shape}"
        )


    added = main_output + shortcut_output


    relu_output = np.maximum(0, added)

    return relu_output.astype(np.float32)



def main():

    print("\n========================================")
    print(" CNN RESIDUAL BLOCK VERIFICATION")
    print("========================================\n")

   

    input_data = load_hex_data(INPUT_FILE)

    expected_input_size = (
        INPUT_HEIGHT * INPUT_WIDTH * INPUT_CHANNELS
    )

    if input_data.size != expected_input_size:

        raise ValueError(
            f"Input image contains {input_data.size} values. "
            f"Expected {expected_input_size}."
        )


    input_data = input_data.reshape(
        INPUT_HEIGHT,
        INPUT_WIDTH,
        INPUT_CHANNELS,
        order="C"
    )

    print("Original input shape:", input_data.shape)

  

    print("\n----------------------------------------")
    print(" MAIN PATH: CONVOLUTION 1")
    print("----------------------------------------")

    conv1_output = convolution_layer(
        input_data=input_data,
        weight_file=CONV1_WEIGHT_FILE,
        bias_file=CONV1_BIAS_FILE,
        kernel_size=CONV1_KERNEL,
        stride=CONV1_STRIDE,
        output_channels=CONV1_OUTPUT_CHANNELS,
        output_file=CONV1_OUTPUT_FILE,
        layer_name="Convolution 1",
        use_relu=True
    )

  

    print("\n----------------------------------------")
    print(" MAIN PATH: CONVOLUTION 2")
    print("----------------------------------------")

    conv2_output = convolution_layer(
        input_data=conv1_output,
        weight_file=CONV2_WEIGHT_FILE,
        bias_file=CONV2_BIAS_FILE,
        kernel_size=CONV2_KERNEL,
        stride=CONV2_STRIDE,
        output_channels=CONV2_OUTPUT_CHANNELS,
        output_file=CONV2_OUTPUT_FILE,
        layer_name="Convolution 2",
        use_relu=True
    )

 

    print("\n----------------------------------------")
    print(" MAIN PATH: CONVOLUTION 3")
    print("----------------------------------------")

    conv3_output = convolution_layer(
        input_data=conv2_output,
        weight_file=CONV3_WEIGHT_FILE,
        bias_file=CONV3_BIAS_FILE,
        kernel_size=CONV3_KERNEL,
        stride=CONV3_STRIDE,
        output_channels=CONV3_OUTPUT_CHANNELS,
        output_file=CONV3_OUTPUT_FILE,
        layer_name="Convolution 3",
        use_relu=False
    )

  

    print("\n----------------------------------------")
    print(" SHORTCUT PATH: CONVOLUTION SH")
    print("----------------------------------------")


    convsh_output = convolution_layer(
        input_data=input_data,
        weight_file=CONVSH_WEIGHT_FILE,
        bias_file=CONVSH_BIAS_FILE,
        kernel_size=CONVSH_KERNEL,
        stride=CONVSH_STRIDE,
        output_channels=CONVSH_OUTPUT_CHANNELS,
        output_file=CONVSH_OUTPUT_FILE,
        layer_name="Shortcut Convolution",
        use_relu=False
    )

  

    print("\n----------------------------------------")
    print(" RESIDUAL ADDITION + RELU")
    print("----------------------------------------")

  

    final_output = add_and_relu(
        conv3_output,
        convsh_output
    )

    print(
        "Main-path output shape:",
        conv3_output.shape
    )

    print(
        "Shortcut output shape:",
        convsh_output.shape
    )

    print(
        "Residual output shape:",
        final_output.shape
    )


    expected_final_shape = (
        OUTPUT_HEIGHT,
        OUTPUT_WIDTH,
        OUTPUT_CHANNELS
    )

    if final_output.shape != expected_final_shape:

        raise ValueError(
            f"Final output shape is {final_output.shape}, "
            f"expected {expected_final_shape}."
        )


    save_spatial_output(
        final_output,
        FINAL_OUTPUT_FILE
    )

    print("\n========================================")
    print(" FINAL RESIDUAL BLOCK OUTPUT")
    print("========================================")

    print("Final output shape:", final_output.shape)

    print("\nGenerated files:")

    print("1. conv1_output.txt")
    print("2. conv2_output.txt")
    
    print("3. conv3_output.txt")
    print("4. convsh_output.txt")
    print("5. shortcut_addition_output.txt")

    print("\nResidual block executed successfully.")

if __name__ == "__main__":
    main()
