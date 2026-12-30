function ksecret --description "Decode Kubernetes Secret .data entries via kubectl and jq"
    if test (count $argv) -eq 0
        echo "Usage: ksecret <secret-name> [kubectl flags...]" >&2
        return 1
    end

    kubectl get secret $argv -o json | jq -r '.data // {} | to_entries[] | "\(.key): \(.value | @base64d)"'
end
