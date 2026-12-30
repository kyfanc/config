function epoch --description "Convert Unix epoch (seconds/ms) or date string to UTC and local ISO-8601"
    if test (count $argv) -eq 0
        set -l now (date +%s)
        echo "Epoch: $now"
        echo "UTC:   "(date -u -d "@$now" "+%Y-%m-%dT%H:%M:%SZ")
        echo "Local: "(date -d "@$now" "+%Y-%m-%dT%H:%M:%S%z")
        return 0
    end

    set -l input "$argv[1]"
    if string match -qr '^-?[0-9]+$' -- "$input"
        set -l ts "$input"
        set -l digits (string replace -r '^-' '' -- "$ts")
        if test (string length -- "$digits") -ge 13
            set ts (math -s0 "$ts / 1000")
            echo "Detected milliseconds -> $ts s"
        end
        echo "UTC:   "(date -u -d "@$ts" "+%Y-%m-%dT%H:%M:%SZ")
        echo "Local: "(date -d "@$ts" "+%Y-%m-%dT%H:%M:%S%z")
    else
        set -l ts (date -d "$input" +%s)
        or return $status
        echo "Epoch: $ts"
        echo "UTC:   "(date -u -d "@$ts" "+%Y-%m-%dT%H:%M:%SZ")
        echo "Local: "(date -d "@$ts" "+%Y-%m-%dT%H:%M:%S%z")
    end
end
