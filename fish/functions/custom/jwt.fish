function jwt --description "Decode JWT header and payload using jq"
    set -l token ""
    if test (count $argv) -ge 1
        set token "$argv[1]"
    else if not isatty stdin
        read -l token
    else
        echo "Usage: jwt <token> (or pipe token via stdin)" >&2
        return 1
    end

    set token (string trim -- "$token")
    set -l parts (string split '.' -- "$token")
    if test (count $parts) -lt 2
        echo "Invalid JWT: expected at least 2 dot-separated segments" >&2
        return 1
    end

    for idx in 1 2
        set -l seg (string replace -a '-' '+' -- "$parts[$idx]" | string replace -a '_' '/')
        set -l rem (math (string length -- "$seg") % 4)
        if test $rem -ne 0
            set seg "$seg"(string repeat -n (math 4 - $rem) '=')
        end
        printf '%s' "$seg" | base64 -d | jq .
        or return $status
    end
end
