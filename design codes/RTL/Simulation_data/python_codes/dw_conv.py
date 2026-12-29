
import numpy as np
from tensorflow.keras.models import Sequential
from tensorflow.keras.layers import Conv2D, DepthwiseConv2D


# ============================================================
#                     CONFIGURATION
# ============================================================
NUM_BITS = 8
FRACTIONAL_BITS = 3


# Input dimensions
INPUT_HEIGHT = 14
INPUT_WIDTH = 14
INPUT_CHANNELS = 10

# Standard convolution configuration
STANDARD_KERNEL = (1, 1)
STANDARD_OUTPUT_CHANNELS = 10


# Depthwise convolution configuration
DEPTHWISE_KERNEL = (3, 3)
DEPTH_MULTIPLIER = 1



def hex_to_fixed_point(hex_value):

    int_value = int(
        hex_value.strip().replace("0x", "").replace("0X", ""),
        16
    )

    signed_value = (
        int_value
        if int_value < 2**(NUM_BITS - 1)
        else int_value - 2**NUM_BITS
    )

    return signed_value / (2**FRACTIONAL_BITS)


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

    with open(file_path, "r") as f:
        lines = f.readlines()

    data = []

    for line in lines:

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




def load_weights(weight_file, shape):

    weights = load_hex_data(weight_file)

    expected_size = int(np.prod(shape))

    if weights.size != expected_size:

        raise ValueError(
            f"{weight_file}: expected {expected_size} values, "
            f"but found {weights.size}."
        )

    return weights.reshape(shape)


def save_layer_output(layer_output, output_file):

    output = layer_output[0]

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

    print("Output shape:", output.shape)
    print("Output saved to:", output_file)



def reload_spatial_output(file_path, shape):

    data = load_hex_data(file_path)

    height, width, channels = shape

    expected_size = height * width * channels

    if data.size != expected_size:
        raise ValueError(
            f"{file_path}: expected {expected_size} values, "
            f"but found {data.size}."
        )

    
    output = data.reshape(
        (channels, height, width),
        order="C"
    )

    return np.transpose(output, (1, 2, 0))



def build_standard_model(
    weights_path_w,
    weights_path_b
):

    weights = load_weights(
        weights_path_w,
        (
            1,
            1,
            INPUT_CHANNELS,
            STANDARD_OUTPUT_CHANNELS
        )
    )

    biases = load_hex_data(weights_path_b)

    if biases.size != STANDARD_OUTPUT_CHANNELS:

        raise ValueError(
            "Standard convolution bias dimension mismatch."
        )

    model = Sequential()

    model.add(
        Conv2D(
            filters=STANDARD_OUTPUT_CHANNELS,
            kernel_size=STANDARD_KERNEL,
            activation="relu",
            padding="same",
            strides=(1, 1),
            use_bias=True,
            input_shape=(
                INPUT_HEIGHT,
                INPUT_WIDTH,
                INPUT_CHANNELS
            ),
            weights=[
                weights,
                biases
            ]
        )
    )

    return model
def build_depthwise_model(
    weights_path_w,
    weights_path_b
):

    weights = load_weights(
        weights_path_w,
        (
            3,
            3,
            STANDARD_OUTPUT_CHANNELS,
            DEPTH_MULTIPLIER
        )
    )

    biases = load_hex_data(weights_path_b)

    expected_bias_size = (
        STANDARD_OUTPUT_CHANNELS * DEPTH_MULTIPLIER
    )

    if biases.size != expected_bias_size:

        raise ValueError(
            "Depthwise convolution bias dimension mismatch."
        )

    model = Sequential()

    model.add(
        DepthwiseConv2D(
            kernel_size=DEPTHWISE_KERNEL,
            activation=None,
            padding="same",
            strides=(1, 1),
            depth_multiplier=DEPTH_MULTIPLIER,
            use_bias=True,
            input_shape=(
                INPUT_HEIGHT,
                INPUT_WIDTH,
                STANDARD_OUTPUT_CHANNELS
            ),
            weights=[
                weights,
                biases
            ]
        )
    )

    return model



def main():

    print("\n========================================")
    print(" STANDARD + DEPTHWISE CNN VERIFICATION")
    print("========================================\n")

    

    input_file = "input_to_conv.txt"

    standard_weight_file = "conv_1_1_1_8_bit_weight.txt"
    standard_bias_file = "conv_1_8bit_bias.mem"

    depthwise_weight_file = "conv_2_dw_weight.txt"
    depthwise_bias_file = "conv_2_8bit_bias.mem"

    standard_output_file = "output_standard_1x1.txt"

    depthwise_output_file = (
        "output_depthwise_3x3.txt"
    )

  

    input_data = load_hex_data(input_file)

    expected_size = (
        INPUT_HEIGHT * INPUT_WIDTH * INPUT_CHANNELS
    )

    if input_data.size != expected_size:

        raise ValueError(
            f"Input contains {input_data.size} values. "
            f"Expected {expected_size}."
        )


    input_data = input_data.reshape(
        (
            1,
            INPUT_HEIGHT,
            INPUT_WIDTH,
            INPUT_CHANNELS
        ),
        order="C"
    )

    print("Input shape:", input_data.shape)

 

    print("\n----------------------------------------")
    print(" LAYER 1: 1x1 STANDARD CONVOLUTION")
    print("----------------------------------------")

    standard_model = build_standard_model(
        standard_weight_file,
        standard_bias_file
    )

    standard_output = standard_model.predict(
        input_data,
        verbose=0
    )

    print(
        "Standard convolution output shape:",
        standard_output.shape
    )


    save_layer_output(
        standard_output,
        standard_output_file
    )

   

    print("\nReloading standard convolution output...")

    quantized_standard_output = reload_spatial_output(
        standard_output_file,
        (
            INPUT_HEIGHT,
            INPUT_WIDTH,
            STANDARD_OUTPUT_CHANNELS
        )
    )


    quantized_standard_output = np.expand_dims(
        quantized_standard_output,
        axis=0
    )

    print(
        "Depthwise input shape:",
        quantized_standard_output.shape
    )



    print("\n----------------------------------------")
    print(" LAYER 2: 3x3 DEPTHWISE CONVOLUTION")
    print("----------------------------------------")

    depthwise_model = build_depthwise_model(
        depthwise_weight_file,
        depthwise_bias_file
    )

    depthwise_output = depthwise_model.predict(
        quantized_standard_output,
        verbose=0
    )

    print(
        "Depthwise convolution output shape:",
        depthwise_output.shape
    )


    save_layer_output(
        depthwise_output,
        depthwise_output_file
    )


    print("\n========================================")
    print(" FINAL OUTPUT")
    print("========================================")

    print(
        "Final depthwise output shape:",
        depthwise_output.shape
    )

    print("\nGenerated files:")
    print("1. output_standard_1x1.txt")
    print("2. output_depthwise_3x3.txt")

    print("\nBoth layers executed successfully.")


if __name__ == "__main__":
    main()
