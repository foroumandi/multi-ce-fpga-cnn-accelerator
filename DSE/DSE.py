import math
import time


def calculate_pecoli(
        layers,
        dsp,
        freq,
        pooling_layers=None,
        ps=2,
        row_nums=None,
        row_nums_pooling=None,
        available_bw=10,
        available_brams=2000):

    num_layers = len(layers)

    PEcoli = [0] * num_layers



    if row_nums is None:
        raise ValueError("row_nums must be provided.")

    if len(row_nums) != num_layers:
        raise ValueError(
            f"row_nums has {len(row_nums)} entries, "
            f"but layers has {num_layers} layers."
        )

    if pooling_layers is None:
        pooling_layers = []

    if row_nums_pooling is None:
        row_nums_pooling = {}


    def is_depthwise(layer):

        layer_type = str(
            layer.get('type', layer.get('layer_type', 'standard'))
        ).strip().lower().replace('-', '_').replace(' ', '_')

        return (
            layer.get('is_depthwise', False) is True
            or layer_type in {'depthwise', 'depthwise_conv', 'dw'}
        )

    def get_A(layer):

        if is_depthwise(layer):
            return 1

        return layer['Ci']


    depthwise_flags = [is_depthwise(layer) for layer in layers]
    a_values = [1 if depthwise_flags[i] else layers[i]['Ci']
                for i in range(num_layers)]
    has_depthwise = any(depthwise_flags)
    next_standard_indices = [None] * num_layers
    next_standard = None
    for _i in range(num_layers - 1, -1, -1):
        next_standard_indices[_i] = next_standard
        if not depthwise_flags[_i]:
            next_standard = _i

    previous_standard_indices = [None] * num_layers
    previous_standard = None
    for _i in range(num_layers):
        previous_standard_indices[_i] = previous_standard
        if not depthwise_flags[_i]:
            previous_standard = _i

    pooling_layer_set = set(pooling_layers)



    def find_next_standard_layer(index):
        
        return next_standard_indices[index]



    def find_previous_standard_layer(index):
        return previous_standard_indices[index]



    def calculate_dsps(PEcoli_val, Ki):

        return (
            Ki * Ki * (PEcoli_val // 2)
            + (
                Ki * Ki
                if PEcoli_val % 2 != 0
                else 0
            )
        )



    def calculate_pooling_data_bram(
            layers,
            pooling_layers,
            row_nums_pooling,
            ps):

        total_pooling_bram = 0.0

        pooling_details = {}

        if pooling_layers is None:
            return total_pooling_bram, pooling_details

        if row_nums_pooling is None:
            return total_pooling_bram, pooling_details
        for pool_idx in pooling_layers:
            if pool_idx >= len(layers):
                continue

            if pool_idx not in row_nums_pooling:
                continue

            prev_layer = layers[pool_idx]

            Hout_pool = (
                prev_layer['Houti'] // ps
            )

            C_pool = prev_layer['Ni']

            row_num_pool = (
                row_nums_pooling[pool_idx]
            )

            if C_pool >= 256:

                first_dimension = math.ceil(
                    Hout_pool *
                    row_num_pool /
                    4
                )

                second_dimension = math.ceil(
                    C_pool /
                    512
                )

                bram_pool = (
                    first_dimension *
                    second_dimension /
                    2
                )

            else:

                bram_pool = 0.0
            pooling_details[pool_idx] = {
                'Hout_pool': Hout_pool,
                'C_pool': C_pool,
                'row_num': row_num_pool,
                'BRAM': bram_pool
            }

            total_pooling_bram += bram_pool

        return (
            total_pooling_bram,
            pooling_details
        )

   

    total_pooling_bram, pooling_details = (
        calculate_pooling_data_bram(
            layers,
            pooling_layers,
            row_nums_pooling,
            ps
        )
    )

    # ============================================================
    #                    Workload difference
    # ============================================================

    def calculate_difference(
            current_index,
            next_index,
            PEcoli_current,
            PEcoli_next):

        current_layer = layers[current_index]
        next_layer = layers[next_index]

        Houti = current_layer['Houti']
        Ni = current_layer['Ni']

        next_Houti = next_layer['Houti']
        next_Ni = next_layer['Ni']


        A_current = a_values[current_index]
        A_next = a_values[next_index]


        S_next = next_layer.get('Si', 1)

        immediate_next_index = current_index + 1
        if (
            next_index > immediate_next_index
            and depthwise_flags[immediate_next_index]
        ):
            S_next = layers[immediate_next_index].get('Si', 1)

        if not has_depthwise:

            current_value = (
                Houti
                * current_layer['Ci']
                * math.ceil(
                    Ni / max(PEcoli_current, 1)
                )
                * S_next
            )

            next_value = (
                next_Houti
                * next_layer['Ci']
                * math.ceil(
                    next_Ni / max(PEcoli_next, 1)
                )
            )
        else:
            current_value = (
                Houti
                * A_current
                * math.ceil(
                    Ni / max(PEcoli_current, 1)
                )
                * S_next
            )

            next_value = (
                next_Houti
                * A_next
                * math.ceil(
                    next_Ni / max(PEcoli_next, 1)
                )
            )

        if (
            current_index in pooling_layer_set
        ):
            current_value *= ps

        difference = abs(
            current_value -
            next_value
        )

        return (
            difference,
            current_value,
            next_value
        )

   

    def select_layer_candidate(
            candidates,
            Ni):

        if not candidates:
            return None

      

        min_diff = min(
            candidate[0]
            for candidate in candidates
        )
        best_candidates = [
            candidate
            for candidate in candidates
            if candidate[0] == min_diff
        ]
        divisible_candidates = [
            candidate
            for candidate in best_candidates
            if candidate[1]
        ]

        if divisible_candidates:

            return max(
                divisible_candidates,
                key=lambda x: x[2]
            )

        quotient_groups = {}

        for candidate in best_candidates:

            k = candidate[2]

            quotient = math.ceil(
                Ni / k
            )

            remainder = Ni % k

            if quotient not in quotient_groups:

                quotient_groups[quotient] = []

            quotient_groups[quotient].append(
                (candidate, remainder)
            )  
        same_group_candidates = []

        for group_candidates in quotient_groups.values():

            if len(group_candidates) > 1:

                same_group_candidates.extend(
                    group_candidates
                )
        if same_group_candidates:

            selected_candidate, selected_remainder = max(
                same_group_candidates,
                key=lambda x: (
                    x[1],
                    x[0][2]
                )
            )

            return selected_candidate

       

        return max(
            best_candidates,
            key=lambda x: x[2]
        )



    last_layer_idx = num_layers - 1

    PEcoli[last_layer_idx] = (
        layers[last_layer_idx]['Ni']
    )

 

    best_PEcoli_set = None

    best_total_diff = float('inf')

    best_selected_layers = []

    best_last_groups = None
    best_last_remainder = None
    best_last_divisible = False
    best_divisible_count = -1
    best_remainders = None

    best_required_bandwidth = None

    best_total_data_bram = None
    best_offchip_bram_sum = None
    best_onchip_bram_sum = None
    best_total_required_brams = None

    start_time = time.time()

    while PEcoli[last_layer_idx] >= 1:

        valid = True

        PEcoli_temp = PEcoli[:]


        for i in range(
                last_layer_idx - 1,
                -1,
                -1):

            layer = layers[i]

            Ni = layer['Ni']
            Ki = layer['Ki']
            candidates = []


            next_index = find_next_standard_layer(i)

            if next_index is None:

                PEcoli_temp[i] = Ni

                continue
            for k in range(
                    1,
                    Ni + 1):

                dsp_required = calculate_dsps(
                    k,
                    Ki
                )
                if dsp_required > dsp:
                    continue

                diff, cur_val, next_val = (
                    calculate_difference(
                        i,
                        next_index,
                        k,
                        PEcoli_temp[next_index]
                    )
                )


                if (
                    i == 0
                    and cur_val > next_val
                ):
                    continue

                divisible = (
                    Ni % k == 0
                )
                candidates.append(
                    (
                        diff,
                        divisible,
                        k
                    )
                )


            if not candidates:

                valid = False
                break
            selected_candidate = (
                select_layer_candidate(
                    candidates,
                    Ni
                )
            )

            if selected_candidate is None:

                valid = False
                break

            best_diff, best_div, best_k = (
                selected_candidate
            )

            PEcoli_temp[i] = best_k



        if not valid:

            PEcoli[last_layer_idx] -= 1
            continue

     

        total_dsps = sum(
            calculate_dsps(
                PEcoli_temp[j],
                layers[j]['Ki']
            )
            for j in range(num_layers)
        )

        if total_dsps > dsp:

            PEcoli[last_layer_idx] -= 1
            continue

      

        layer_infos = []

        total_data_bram = 0.0

        total_diff = 0

        for i in range(num_layers):

            layer = layers[i]

            Ki = layer['Ki']
            Ci = layer['Ci']
            Ni = layer['Ni']
            Houti = layer['Houti']

            A_i = a_values[i]

            depthwise = depthwise_flags[i]

            PEcoli_i = PEcoli_temp[i]

           

            bandwidth = (
                (Ki * Ki * PEcoli_i) / Houti
            ) * freq / 1000

        

            weight_bram_threshold = Ni if depthwise else Ci 
                   

            weight_bram = (
                math.ceil(
                    (
                        A_i
                        * (
                            Ni /
                            PEcoli_i
                        )
                    ) / 512
                )
                *
                math.ceil(
                    PEcoli_i
                    * Ki
                    * Ki
                    / 4
                )
            ) / 2 if weight_bram_threshold >= 256 else 0

          

            if depthwise:

                offchip_weight_bram = 0.0

            else:

                offchip_weight_bram = (
                    math.ceil(
                        (
                            A_i * 2
                        ) / 512
                    )
                    *
                    math.ceil(
                        PEcoli_i
                        * Ki
                        * Ki
                        / 4
                    )
                ) / 2 if  A_i >= 256 else 0

           

            databuf_bram = (
                math.ceil(
                    Houti
                    * row_nums[i]
                    / 4
                )
                *
                math.ceil(
                    Ni /
                    512
                )
            ) / 2 if Ni >= 256 else 0

            total_data_bram += databuf_bram

           
            if not depthwise:

                next_index = (
                    find_next_standard_layer(i)
                )

                if next_index is not None:

                    diff, _, _ = (
                        calculate_difference(
                            i,
                            next_index,
                            PEcoli_temp[i],
                            PEcoli_temp[next_index]
                        )
                    )

                    total_diff += diff


            layer_infos.append(
                {
                    'index': i,

                    'depthwise': depthwise,

                    'A_i': A_i,

                    'bandwidth': bandwidth,

                    'bbtr': (
                        (
                            weight_bram
                            - offchip_weight_bram
                        )
                        /
                        bandwidth
                        if bandwidth > 0
                        else 0
                    ),

                    'weight_bram': weight_bram,

                    'offchip_weight_bram':
                        offchip_weight_bram
                }
            )

       

        sorted_layers = sorted(
            [
                l
                for l in layer_infos
                if (
                    l['bbtr'] > 0
                    and not l['depthwise']
                )
            ],
            key=lambda x: (
                -x['bbtr'],
                x['index']
            )
        )

        cumulative_bw = 0.0

        selected_layers = []

        for l in sorted_layers:

            if (
                cumulative_bw
                + l['bandwidth']
                <= available_bw
            ):

                cumulative_bw += (
                    l['bandwidth']
                )

                selected_layers.append(
                    l['index']
                )

        

        onchip_layers = [
            i
            for i in range(num_layers)
            if i not in selected_layers
        ]

     

        offchip_bram_sum = sum(
            layer_infos[i][
                'offchip_weight_bram'
            ]
            for i in selected_layers
        )


        onchip_bram_sum = sum(
            layer_infos[i][
                'weight_bram'
            ]
            for i in onchip_layers
        )

       

        total_required_brams = (
            total_data_bram
            + offchip_bram_sum
            + onchip_bram_sum
            + total_pooling_bram
        )

  
        if (
            total_required_brams
            > available_brams
        ):

            PEcoli[last_layer_idx] -= 1
            continue

       

        last_Ni = (
            layers[last_layer_idx]['Ni']
        )

        last_PEcoli = (
            PEcoli_temp[last_layer_idx]
        )

        last_groups = math.ceil(
            last_Ni /
            last_PEcoli
        )

        last_remainder = (
            last_Ni %
            last_PEcoli
        )

        last_divisible = (
            last_remainder == 0
        )

        

        divisible_count = sum(
            1
            for i in range(num_layers)
            if (
                layers[i]['Ni']
                %
                PEcoli_temp[i]
                == 0
            )
        )
   
        current_remainders = [
            layers[i]['Ni'] % PEcoli_temp[i]
            for i in range(num_layers)
        ]

        better = False

        if best_PEcoli_set is None:
            better = True

        elif total_diff < best_total_diff:
            better = True

        elif total_diff == best_total_diff:

            if divisible_count > best_divisible_count:
                better = True

            elif divisible_count == best_divisible_count:

                for i in range(last_layer_idx, -1, -1):
                    if current_remainders[i] > best_remainders[i]:
                        better = True
                        break
                    elif current_remainders[i] < best_remainders[i]:
                        better = False
                        break

                if current_remainders == best_remainders:
                    for i in range(last_layer_idx, -1, -1):
                        if PEcoli_temp[i] > best_PEcoli_set[i]:
                            better = True
                            break
                        elif PEcoli_temp[i] < best_PEcoli_set[i]:
                            better = False
                            break

        if better:

            best_PEcoli_set = (
                PEcoli_temp[:]
            )

            best_total_diff = (
                total_diff
            )

            best_selected_layers = (
                selected_layers[:]
            )

            best_last_groups = (
                last_groups
            )

            best_last_remainder = (
                last_remainder
            )

            best_last_divisible = (
                last_divisible
            )

            best_divisible_count = divisible_count
            best_remainders = current_remainders[:]
            best_required_bandwidth = cumulative_bw

            best_total_data_bram = (
                total_data_bram
            )

            best_offchip_bram_sum = (
                offchip_bram_sum
            )

            best_onchip_bram_sum = (
                onchip_bram_sum
            )

            best_total_required_brams = (
                total_required_brams
            )

        PEcoli[last_layer_idx] -= 1

    end_time = time.time()

    runtime = (
        end_time -
        start_time
    )

  
    if best_PEcoli_set is None:

        raise ValueError(
            "Cannot fit within constraints."
        )

    print(
        "\nFINAL BEST PEcoli RESULT:"
    )

    print(
        best_PEcoli_set
    )
    print(
        f"Selected OFF-CHIP layers: "
        f"{best_selected_layers}"
    )

    onchip_result = [
        i
        for i in range(num_layers)
        if i not in best_selected_layers
    ]

    print(
        f"Selected ON-CHIP layers: "
        f"{onchip_result}"
    )

    print(
        f"Total workload difference (global cost C): "
        f"{best_total_diff}"
    )
    print(
        f"Number of divisible layers: "
        f"{best_divisible_count}"
    )

    print(
        f"Final required bandwidth for selected OFF-CHIP layers: "
        f"{best_required_bandwidth:.6f} GB/s "
        f"(available budget: {available_bw:.6f} GB/s)"
    )

    print(
        f"Sum of per-layer bandwidth across all layers: "
        f"{sum(((layers[i]['Ki'] ** 2 * best_PEcoli_set[i]) / layers[i]['Houti']) * freq / 1000 for i in range(num_layers)):.6f} GB/s"
    )
    print(
        f"Last-layer PE_Ci: "
        f"{best_PEcoli_set[last_layer_idx]}"
    )


    print(
        f"Last-layer execution groups: "
        f"{best_last_groups}"
    )

    print(
        f"Last-layer remainder: "
        f"{best_last_remainder}"
    )

   

    total_dsps_final = sum(
        calculate_dsps(
            best_PEcoli_set[i],
            layers[i]['Ki']
        )
        for i in range(num_layers)
    )
    print(
        f"Total DSP usage: "
        f"{total_dsps_final}"
    )

 

    print(
        "\nBRAM BREAKDOWN:"
    )

    print(
        f"Convolution data-buffer BRAM: "
        f"{best_total_data_bram}"
    )

    print(
        f"On-chip weight BRAM: "
        f"{best_onchip_bram_sum}"
    )
    print(
        f"Off-chip weight BRAM: "
        f"{best_offchip_bram_sum}"
    )

    print(
        f"Pooling data-buffer BRAM: "
        f"{total_pooling_bram}"
    )
    print(
        f"Total required BRAM: "
        f"{best_total_required_brams}"
    )


    print(
        f"Available BRAM: "
        f"{available_brams}"
    )

    print(
        f"Remaining BRAM: "
        f"{available_brams - best_total_required_brams}"
    )

   

    print("\nPER-LAYER BBTR AND MEMORY INFORMATION:")

    print(
        f"{'Layer':>5} "
        f"{'Type':>10} "
        f"{'PE_Ci':>6} "
        f"{'Bandwidth':>12} "
        f"{'Weight BRAM':>13} "
        f"{'Off-chip BRAM':>15} "
        f"{'BBTR':>12} "
        f"{'Placement':>11}"
    )

    for i in range(num_layers):

        layer = layers[i]
        Ki = layer['Ki']
        Ni = layer['Ni']
        Houti = layer['Houti']
        A_i = a_values[i]
        PEcoli_i = best_PEcoli_set[i]
        depthwise = depthwise_flags[i]

        bandwidth = (
            (Ki * Ki * PEcoli_i) / Houti
        ) * freq / 1000

        weight_bram_threshold = Ni if depthwise else layer['Ci']

        weight_bram = (
            math.ceil(
                (A_i * (Ni / PEcoli_i)) / 512
            )
            * math.ceil(
                PEcoli_i * Ki * Ki / 4
            )
        ) / 2 if weight_bram_threshold >= 256 else 0.0

        if depthwise:
            offchip_weight_bram = 0.0
        else:
            offchip_weight_bram = (
                math.ceil((A_i * 2) / 512)
                * math.ceil(PEcoli_i * Ki * Ki / 4)
            ) / 2 if A_i >= 256 else 0.0

        bbtr = (
            (weight_bram - offchip_weight_bram) / bandwidth
            if bandwidth > 0
            else 0.0
        )

        layer_type = "DW" if depthwise else "Standard"
        placement = (
            "OFF-CHIP"
            if i in best_selected_layers
            else "ON-CHIP"
        )
        print(
            f"{i:5d} "
            f"{layer_type:>10} "
            f"{PEcoli_i:6d} "
            f"{bandwidth:12.6f} "
            f"{weight_bram:13.2f} "
            f"{offchip_weight_bram:15.2f} "
            f"{bbtr:12.6f} "
            f"{placement:>11}"
        )



    print(
        "\nPOOLING BRAM DETAILS:"
    )

    if pooling_details:

        for pool_idx in sorted(
                pooling_details):

            detail = (
                pooling_details[pool_idx]
            )

            print(
                f"Pooling layer {pool_idx}: "
                f"Hout_pool={detail['Hout_pool']}, "
                f"C_pool={detail['C_pool']}, "
                f"row_num={detail['row_num']}, "
                f"BRAM={detail['BRAM']}"
            )

    else:

        print(
            "No pooling BRAM was allocated."
        )



    print(
        "\nDEPTHWISE LAYER INFORMATION:"
    )

    depthwise_layers = [
        i for i, flag in enumerate(depthwise_flags) if flag
    ]

    if depthwise_layers:

        for i in depthwise_layers:

            layer = layers[i]

            print(
                f"Layer {i}: "
                f"Hout={layer['Houti']}, "
                f"Ci={layer['Ci']}, "
                f"Ni={layer['Ni']}, "
                f"Ki={layer['Ki']}, "
                f"Si={layer['Si']}, "
                f"Ai={get_A(layer)}, "
                f"PE_Ci={best_PEcoli_set[i]}"
            )

    else:

        print(
            "No depthwise layers detected."
        )



    print(
        "\nSTANDARD CONVOLUTION PE SELECTION:"
    )

    for i in range(num_layers):

        if depthwise_flags[i]:
            continue

        next_index = (
            find_next_standard_layer(i)
        )

        if next_index is None:

            print(
                f"Layer {i}: "
                f"PE_Ci={best_PEcoli_set[i]}, "
                f"no following standard convolution"
            )

        else:

            print(
                f"Layer {i}: "
                f"PE_Ci={best_PEcoli_set[i]} "
                f"<-- balanced with "
                f"standard layer {next_index} "
                f"(PE_Ci={best_PEcoli_set[next_index]})"
            )

  

    print(
        f"\nTotal runtime of search: "
        f"{runtime:.2f} seconds"
    )

    return best_PEcoli_set


# =================================================================
# Network Parameters
# =================================================================

layers = [

      {'Houti': 224, 'Ci': 3,   'Ni': 64,  'Ki': 3, 'Si': 1},
        {'Houti': 224, 'Ci': 64,  'Ni': 64,  'Ki': 3, 'Si': 1},
        {'Houti': 112, 'Ci': 64,  'Ni': 128, 'Ki': 3, 'Si': 1},
        {'Houti': 112, 'Ci': 128, 'Ni': 128, 'Ki': 3, 'Si': 1},
        {'Houti': 56,  'Ci': 128, 'Ni': 256, 'Ki': 3, 'Si': 1},
        {'Houti': 56,  'Ci': 256, 'Ni': 256, 'Ki': 3, 'Si': 1},
        {'Houti': 56,  'Ci': 256, 'Ni': 256, 'Ki': 3, 'Si': 1},
        {'Houti': 28,  'Ci': 256, 'Ni': 512, 'Ki': 3, 'Si': 1},
        {'Houti': 28,  'Ci': 512, 'Ni': 512, 'Ki': 3, 'Si': 1},
        {'Houti': 28,  'Ci': 512, 'Ni': 512, 'Ki': 3, 'Si': 1},
        {'Houti': 14,  'Ci': 512, 'Ni': 512, 'Ki': 3, 'Si': 1},
        {'Houti': 14,  'Ci': 512, 'Ni': 512, 'Ki': 3, 'Si': 1},
        {'Houti': 14,  'Ci': 512, 'Ni': 512, 'Ki': 3, 'Si': 1},
]


# =================================================================
# DSE parameters
# =================================================================

dsp = 3580 #(DSP budget - FC DSP)


freq = 150

pooling_layers = [1,3,6,9,12]

ps = 2


row_nums = [4,2, 4,2,4,4,2,4,4,2,4,4,2]              #Number of rows in the data buffers

row_nums_pooling = {1: 4,
    3: 4,
    6: 4,
    9: 4,
    12: 140}     
available_bw = 9.3 #(B.W budget - FC B.W)

available_brams = 1470




result = calculate_pecoli(
    layers,
    dsp,
    freq,
    pooling_layers,
    ps,
    row_nums,
    row_nums_pooling,
    available_bw,
    available_brams
)
