#!/bin/bash
set -euo pipefail

declare -A NVME_JSON
declare -A NVME_SERIAL_NUMBERS

LOOP_FOREVER=${LOOP_FOREVER:-}
DESTINATION=${DESTINATION:-}
NVME_DRIVES=()
NVME_SERIAL_NUMBERS=()

function get_metrics() {
    local METRIC_NAME=$1
    local JSON_KEY=$2
    local HELP_TEXT=$3
    echo "# HELP nvme_${METRIC_NAME} ${HELP_TEXT}"
    echo "# TYPE nvme_${METRIC_NAME} gauge"

    for drive in "${NVME_DRIVES[@]}"; do
        local VALUE=$(jq -r ".\"$JSON_KEY\"" <<< "${NVME_JSON[${drive}]}")
        if [[ "$VALUE" != "null" ]]; then
            echo "nvme_${METRIC_NAME}{device=\"/dev/${drive}\", serial=\"${NVME_SERIAL_NUMBERS[${drive}]}\"} $VALUE"
        fi
    done
}

function get_metric_data() {
    NVME_DRIVE_JSON=$(nvme list -o json)
    NVME_DRIVES=()

    for devicePath in $(jq -r '.Devices[].DevicePath' <<< "$NVME_DRIVE_JSON")
    do
        drive=$(basename "$devicePath")
        NVME_DRIVES+=($drive)
        NVME_JSON[${drive}]=$(nvme smart-log "/dev/${drive}" -o json)
        NVME_SERIAL_NUMBERS[${drive}]=$(jq --arg path "$devicePath" -r '.Devices[] | select(.DevicePath == $path) | .SerialNumber' <<< "$NVME_DRIVE_JSON")
    done

    get_metrics \
        "critical_warning" \
        "critical_warning" \
        "Critical warnings for the state of the controller"
    get_metrics \
        "temperature" \
        "temperature" \
        "Temperature in degrees Kelvin"
    get_metrics \
        "avail_spare" \
        "avail_spare" \
        "Normalized percentage of remaining spare capacity available"
    get_metrics \
        "spare_thresh" \
        "spare_thresh" \
        "Async event completion may occur when avail spare < threshold"
    get_metrics \
        "percent_used" \
        "percent_used" \
        "Vendor specific estimate of the percentage of life used"
    get_metrics \
        "endurance_grp_critical_warning_summary" \
        "endurance_grp_critical_warning_summary" \
        "Critical warnings for the state of endurance groups"
    get_metrics \
        "data_units_read" \
        "data_units_read" \
        "Number of 512 byte data units host has read"
    get_metrics \
        "data_units_written" \
        "data_units_written" \
        "Number of 512 byte data units the host has written"
    get_metrics \
        "host_read_commands" \
        "host_read_commands" \
        "Number of read commands completed"
    get_metrics \
        "host_write_commands" \
        "host_write_commands" \
        "Number of write commands completed"
    get_metrics \
        "controller_busy_time" \
        "controller_busy_time" \
        "Amount of time in minutes controller busy with IO commands"
    get_metrics \
        "power_cycles" \
        "power_cycles" \
        "Number of power cycles"
    get_metrics \
        "power_on_hours" \
        "power_on_hours" \
        "Number of power on hours"
    get_metrics \
        "unsafe_shutdowns" \
        "unsafe_shutdowns" \
        "Number of unsafe shutdowns"
    get_metrics \
        "media_errors" \
        "media_errors" \
        "Number of unrecovered data integrity errors"
    get_metrics \
        "num_err_log_entries" \
        "num_err_log_entries" \
        "Lifetime number of error log entries"
    get_metrics \
        "warning_temp_time" \
        "warning_temp_time" \
        "Amount of time in minutes temperature > warning threshold"
    get_metrics \
        "critical_comp_time" \
        "critical_comp_time" \
        "Amount of time in minutes temperature > critical threshold"
    get_metrics \
        "thm_temp1_trans_count" \
        "thm_temp1_trans_count" \
        "Number of times controller has taken action due to first temperature threshold"
    get_metrics \
        "nvme_thm_temp2_trans_count" \
        "nvme_thm_temp2_trans_count" \
        "Number of times controller has taken action due to second temperature threshold"
    get_metrics \
        "nvme_thm_temp1_trans_time" \
        "nvme_thm_temp1_trans_time" \
        "Total number of seconds controller has taken action due to first temperature threshold"
    get_metrics \
        "nvme_thm_temp2_trans_time" \
        "nvme_thm_temp2_trans_time" \
        "Total number of seconds controller has taken action due to second temperature threshold"
    # loop throuh temperature_sensor_1 through 8
    for i in {1..8}
    do
        get_metrics \
            "temperature_sensor_${i}" \
            "temperature_sensor_${i}" \
            "Temperature in degrees Kelvin for sensor ${i}"
    done
}

function output_metrics() {
    METRICS="$(get_metric_data)"

    if [[ -z "$DESTINATION" ]]
    then
        echo "$METRICS"
    else
        echo "$METRICS" > "$DESTINATION"
    fi
}

if [[ -n "$LOOP_FOREVER" ]]
then
    while true
    do
        output_metrics
        sleep $INTERVAL
    done
else
    output_metrics
fi

