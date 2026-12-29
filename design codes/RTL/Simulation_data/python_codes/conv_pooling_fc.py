
import os
import numpy as np
import tensorflow as tf


# ============================================================
#                     CONFIGURATION
# ============================================================


NUM_BITS = 8
FRACTIONAL_BITS = 3

# Input image dimensions
INPUT_HEIGHT = 14
INPUT_WIDTH = 14
INPUT_CHANNELS = 10

# Convolution configurations
CONV1_KERNEL = (3, 3)
CONV1_OUTPUT_CHANNELS = 10

CONV2_KERNEL = (3, 3)
CONV2_OUTPUT_CHANNELS = 10

# Pooling configuration
POOL_SIZE = (2, 2)
POOL_STRIDES = (2, 2)

# Fully connected dimensions
FC1_OUTPUT_DIM = 10
FC2_OUTPUT_DIM = 10
FC3_OUTPUT_DIM = 6


# ============================================================
#                    FILE PATHS
# ============================================================

INPUT_FILE = "input_to_conv.txt"


CONV1_WEIGHT_FILE = "conv_1_weight.txt"
CONV1_BIAS_FILE = "conv_1_8bit_bias.mem"

CONV2_WEIGHT_FILE = "conv_2_weight.txt"
CONV2_BIAS_FILE = "conv_2_8bit_bias.mem"


FC1_WEIGHT_FILE = "fc1_w.txt"
FC1_BIAS_FILE = "fc1_b.mem"

FC2_WEIGHT_FILE = "fc2_w.txt"
FC2_BIAS_FILE = "fc2_b.mem"

FC3_WEIGHT_FILE = "fc3_w.txt"
FC3_BIAS_FILE = "fc3_b.mem"


# ============================================================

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




def save_conv_output(output, output_file):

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





def save_pooling_output(output, output_file):

    save_conv_output(output, output_file)





def save_fc_output(output, output_file):

    with open(output_file, "w") as f:

        for value in output.flatten():

            hex_value = float_to_fixed_point(value)

            f.write(f"{hex_value}\n")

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




def reload_fc_output(output_file, expected_dim):

    quantized_output = load_hex_data(output_file)

    if quantized_output.size != expected_dim:

        raise ValueError(
            f"{output_file}: expected {expected_dim} values, "
            f"but found {quantized_output.size}."
        )

    return quantized_output




def convolution_layer(
    input_data,
    weight_file,
    bias_file,
    kernel_size,
    output_channels,
    output_file,
    layer_name
):

    input_channels = input_data.shape[2]

   

    weight_shape = (
        kernel_size[0],
        kernel_size[1],
        input_channels,
        output_channels
    )

    weights = load_weights(weight_file, weight_shape)

    biases = load_bias(bias_file)

    if biases.size != output_channels:

        raise ValueError(
            f"{layer_name}: bias count does not match output channels."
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
        strides=[1, 1, 1, 1],
        padding="SAME"
    )


    conv_output = tf.nn.bias_add(
        conv_output,
        bias_tensor
    )


    conv_output = tf.nn.relu(conv_output)


    output = conv_output.numpy()[0]


    save_conv_output(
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




def pooling_layer(input_data, output_file):

    input_tensor = tf.convert_to_tensor(
        np.expand_dims(input_data, axis=0),
        dtype=tf.float32
    )

    pooled = tf.nn.max_pool2d(
        input_tensor,
        ksize=POOL_SIZE,
        strides=POOL_STRIDES,
        padding="VALID"
    )

    output = pooled.numpy()[0]


    save_pooling_output(
        output,
        output_file
    )


    quantized_output = reload_spatial_output(
        output_file,
        output.shape
    )

    print(
        f"Pooling: "
        f"Input shape = {input_data.shape}, "
        f"Output shape = {quantized_output.shape}"
    )

    return quantized_output




def fully_connected_layer(
    input_data,
    weight_file,
    bias_file,
    output_file,
    layer_name,
    output_dim,
    use_relu=True
):


    input_vector = input_data.reshape(-1, order="C")

    input_dim = input_vector.size


    biases = load_bias(bias_file)

    if biases.size != output_dim:

        raise ValueError(
            f"{layer_name}: bias count does not match output dimension."
        )

   

    weights = load_weights(
        weight_file,
        (input_dim, output_dim)
    )


    output = np.matmul(
        input_vector,
        weights
    ) + biases


    if use_relu:
        output = np.maximum(output, 0)

    output = output.astype(np.float32)


    save_fc_output(
        output,
        output_file
    )


    quantized_output = reload_fc_output(
        output_file,
        output_dim
    )

    print(
        f"{layer_name}: "
        f"Input dimension = {input_dim}, "
        f"Output dimension = {output_dim}"
    )

    return quantized_output



def main():

    print("\n========================================")
    print("      CNN FIXED-POINT VERIFICATION")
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

    print("Input image shape:", input_data.shape)

   

    conv1_output = convolution_layer(
        input_data=input_data,
        weight_file=CONV1_WEIGHT_FILE,
        bias_file=CONV1_BIAS_FILE,
        kernel_size=CONV1_KERNEL,
        output_channels=CONV1_OUTPUT_CHANNELS,
        output_file="conv1_output.txt",
        layer_name="Convolution 1"
    )

  

    conv2_output = convolution_layer(
        input_data=conv1_output,
        weight_file=CONV2_WEIGHT_FILE,
        bias_file=CONV2_BIAS_FILE,
        kernel_size=CONV2_KERNEL,
        output_channels=CONV2_OUTPUT_CHANNELS,
        output_file="conv2_output.txt",
        layer_name="Convolution 2"
    )

   

    pooling_output = pooling_layer(
        input_data=conv2_output,
        output_file="pooling_output.txt"
    )


    fc1_output = fully_connected_layer(
        input_data=pooling_output,
        weight_file=FC1_WEIGHT_FILE,
        bias_file=FC1_BIAS_FILE,
        output_file="fc1_output.txt",
        layer_name="Fully Connected 1",
        output_dim=FC1_OUTPUT_DIM,
        use_relu=True
    )

   

    fc2_output = fully_connected_layer(
        input_data=fc1_output,
        weight_file=FC2_WEIGHT_FILE,
        bias_file=FC2_BIAS_FILE,
        output_file="fc2_output.txt",
        layer_name="Fully Connected 2",
        output_dim=FC2_OUTPUT_DIM,
        use_relu=True
    )

   

    fc3_output = fully_connected_layer(
        input_data=fc2_output,
        weight_file=FC3_WEIGHT_FILE,
        bias_file=FC3_BIAS_FILE,
        output_file="fc3_output.txt",
        layer_name="Fully Connected 3",
        output_dim=FC3_OUTPUT_DIM,
        use_relu=True
    )

 

    print("\n========================================")
    print("          FINAL CNN OUTPUT")
    print("========================================")

    print("Final output:", fc3_output)

    print("\nAll six layers executed successfully.")

    print("\nGenerated files:")

    print("1. conv1_output.txt")
    print("2. conv2_output.txt")
    print("3. pooling_output.txt")
    print("4. fc1_output.txt")
    print("5. fc2_output.txt")
    print("6. fc3_output.txt")


if __name__ == "__main__":
    main()
