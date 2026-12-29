# Multi-CE FPGA CNN Accelerator: Design Source Codes

This repository provides the design source codes of the multi-computing-engine (multi-CE) FPGA CNN accelerator presented in the paper:

"A Multi-CE FPGA CNN Accelerator with Computation–Memory Co-Optimization and BBTR-Guided Weight Placement"

The repository contains the design-space exploration (DSE) source code, Verilog RTL implementation, example designs, testbenches, and simulation data used to verify the functionality of the accelerator.

## 1. Repository Contents

The main design codes folder contains the following components:

- DSE: Source code for design-space exploration and network configuration.
- design codes/RTL: Verilog RTL source codes, example designs, testbenches, and data for Vivado and Python simulations.

### 1.1. Design-Space Exploration (DSE)

The DSE directory contains the Python source code for the proposed design-space exploration method. The DSE code determines the layer-wise parallelism factors and weight-placement decisions based on the network parameters and resource constraints.

The VGG16 network parameters are defined directly in `DSE.py`. To explore another CNN architecture, modify these parameters according to the target network.

For depthwise convolutional layers, set `"type": "depthwise"` in the corresponding layer configuration.

### 1.2. RTL Source Codes and Example Designs

The design codes/RTL directory contains the Verilog source codes of the accelerator, example top modules, testbenches, and the data required for Vivado and Python simulations.

The example designs demonstrate how the provided RTL modules can be connected to implement different CNN architectures and operations. They also provide test cases for verifying the functionality of the accelerator.

### 1.3. Simulation Data

The design codes/RTL/Simulation_data directory contains the input and reference data used in both Vivado and Python simulations.

The data used in the two simulation environments represent the same values but are arranged in different formats to meet the requirements of each simulation.

The Python simulation results can be compared with the Vivado simulation outputs to verify the correctness of the RTL implementation.

## 2. Python Simulation

The simulation_data/python_codes directory contains Python scripts for the three example designs.

The scripts generate reference results for comparison with the corresponding RTL simulation outputs. The required input, weight, and bias data are provided in the associated simulation data files. Place the required data files in the same directory as the corresponding Python script before running it.

The Python simulations use NumPy and TensorFlow.

## 3. Vivado Simulation

The RTL example designs were developed and tested using Xilinx Vivado 2019.1. The simulation_data/vivado_sim directory contains the simulation data files required by the corresponding testbenches.

Follow the instructions in this README to configure the DSP48 Macro, prepare the testbench, and run the simulations.

### 3.1. DSP48 Macro Configuration

First create the dsp_wrapper module as follows:

1. Open IP Integrator and select Create Block Design.
2. Set the block design name to `mult_dsp`.
3. Select Add IP and add DSP48 Macro.
4. In the DSP48 Macro configuration, set the instruction field to `(A+D)*B`.
5. Set the pipeline options to By Tier.
6. Under Implementation → Input port properties, configure the input widths as follows:
   - D: 25 bits
   - A: 25 bits
   - B: 8 bits
7. Create external ports for the IP.
8. Generate an HDL wrapper for the block design.
9. Synthesize the generated design and run post-synthesis simulation.

### 3.2. Simulation Data Setup

Copy the contents of the simulation data directory, including the required `.mem` files, into the following Vivado simulation directory:

`<project_directory>/sim_1/synth/func/xsim`

Note: In the provided example designs, the network sizes are relatively small. Consequently, Vivado synthesis may implement some memories using Distributed RAM rather than BRAM. For larger network configurations, BRAM implementation may be inferred.

### Simulation Considerations

The following modifications and exclusions are made in the example designs for simulation purposes:

1. Some internal signals are exposed as module ports to facilitate simulation and verification.
2. The circular shift unit of the first convolutional layer is moved to the testbench. Therefore, the testbench provides the required circularly shifted input data during simulation.
3. The input-data and weight buffers of the original design are excluded from the simulation implementation. The corresponding input data and weights are provided through the simulation setup.
4. Standard, depthwise, and shortcut convolutional layers use the same convolution module. The module is configured using different parameters:
   - For standard convolution, the module uses the corresponding input-channel parameter (`Ci`).
   - For depthwise convolution, `Ci` is set to 1.
   - For shortcut convolution, the parameter `shortcut` is set to 1.

## 4. Example Designs

The following sections describe the provided example designs, their functionality, and the corresponding simulation outputs.

### 4.1. conv_pooling_fc_dsp

This example contains convolutional layers, a pooling layer, and fully connected (FC) layers.

The convolutional layers use the same basic structure. Their differences are related to the monitoring of read and write operations at different positions in the network (previous layer, next layer, or both) and the memory implementation (BRAM or Distributed RAM).

For BRAM implementations, byte-level write/read operations are supported.

The module naming convention indicates the configuration of each convolutional layer. For example, `CCM_first_N_parallel_dsp_byte` indicates:

- first: The module is used as the first convolutional layer and monitors the next layer.
- byte: The memories use BRAM with byte-level write/read operations.
- dsp: DSP packing is used in the module.

**Simulation duration:** Approximately 7400 ns.

#### Output Verification

The final network output (FC3 output) is available on the `mem_data_out` signal and is valid when `valid = 1`.

The intermediate outputs can also be monitored using the following signals:

| Network operation | Output signal |
|---|---|
| First convolutional layer (conv_1) | data_out_row_layer_1 |
| Second convolutional layer (conv_2) | data_out_row_layer_2 |
| Pooling layer | data_out_row_pooling |
| FC1 output | data_to_fc when state = 01 |
| FC2 output | data_to_fc when state = 10 |
| Final FC3 output | mem_data_out when valid = 1 |

The testbench feeds the same complete input data to the network three consecutive times, with each pass processing the entire input data. The FC module processes the inputs in batches of the specified batch size (3). Therefore, the FC outputs are repeated three times. This behavior demonstrates that the network produces consistent outputs when the same input data is processed repeatedly.

#### Mapping RTL Outputs to Reference Data

The RTL outputs are organized according to the output channel and row position.

- `address_out_layer_x` identifies the output channel.
- `row_count_x` identifies the row position in the intermediate buffers.

Note: `row_count_x` represents the row number in the intermediate buffers, not necessarily the row number of the produced output data.

The output values can be verified by comparing the RTL signals with the corresponding positions in the Python simulation results.

The provided modules can also be used to construct other CNN networks by connecting the layers according to the required architecture.

### 4.2. DW_conv

This example contains one standard convolutional layer followed by one depthwise convolutional layer.

**Simulation duration:** Approximately 1000 ns.

The following signals can be used to verify the outputs:

- `data_out_row_layer_1`: Output of the standard convolutional layer for the channels identified by `address_out_layer_1`.
- `data_out_row_layer_2`: Output of the depthwise convolutional layer for channel 0.

### 4.3. Shortcut_connection

This example implements a network with three convolutional layers in the main path and one convolutional layer in the shortcut path. An addition operation combines the output of the third convolutional layer in the main path with the output of the convolutional layer in the shortcut path.

**Output verification:**

- `data_out_row_layer_1`: Output of the first convolutional layer in the main path.
- `data_out_row_layer_2`: Output of the second convolutional layer in the main path.
- `data_out_row_layer_3`: Output of the third convolutional layer in the main path.
- `data_out_row_layer_s1`: Output of the convolutional layer in the shortcut path.
- `data_out_row_layer_add1`: Output of the shortcut addition operation for channel 0.

The output values can be checked against the corresponding Python simulation results.

## 5. Building Other CNN Networks

The provided RTL modules can be used as building blocks to construct other CNN architectures. By connecting the convolutional, pooling, fully connected, and shortcut modules according to the required network structure, different CNN networks can be implemented.

The example designs illustrate the module connections and output-monitoring mechanisms required for functional verification.

## 6. Reproducibility

The provided RTL source codes, example designs, testbenches, DSE code, and simulation data are intended to facilitate functional verification and further development of the proposed accelerator.

Please refer to the associated paper for the architectural details, computation–memory co-optimization strategy, BBTR-guided weight placement, and design-space exploration methodology.

## 7. Citation

If you use this source code in your research, please cite the associated paper:

To be completed with the final IEEE bibliographic information after publication.
