function ports --description "List listening TCP sockets with numeric addresses and ports"
    lsof -iTCP -sTCP:LISTEN -nP $argv
end
