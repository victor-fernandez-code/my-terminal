# dlog.jq — formatter for `dlog -j`: one line per JSON log entry,
#   2026-11-28T22:15:15.470978Z INFO  atlas_graphql.app: pca: login accepted
# with the level colored. Lines that aren't JSON are printed unchanged.
#
# Installed by setup-terminal.sh to ~/.config/my-terminal/dlog.jq. Arguments:
#   --arg level  ""|error|warning|...   keep only entries of that level
#   --arg extra  "0"|"1"                also print the remaining fields
#   --arg color  "0"|"1"                ANSI colors on/off
#
# Understands the common field names: timestamp/time/ts/@timestamp,
# level/levelname/severity, logger/name, message/msg.

def c($code): if $color == "1" then "\u001b[\($code)m" else "" end;
def reset: c("0");
def level_color:
  {"trace": "2", "debug": "2", "info": "32", "notice": "32",
   "warn": "33", "warning": "33", "error": "31", "err": "31",
   "critical": "1;31", "crit": "1;31", "fatal": "1;31", "panic": "1;31"}[ascii_downcase] // "0";
def first_of($keys): . as $o | [$keys[] | $o[.] | select(. != null)] | first // "" | tostring;

def ts_keys:     ["timestamp", "time", "ts", "@timestamp"];
def level_keys:  ["level", "levelname", "severity"];
def logger_keys: ["logger", "name"];
def msg_keys:    ["message", "msg"];

. as $line
| (try fromjson catch null) as $j
| if ($j | type) == "object" then
    ($j | first_of(level_keys)) as $lv
    | if $level != "" and ($lv | ascii_downcase) != ($level | ascii_downcase) then empty
      else
        ($j | first_of(ts_keys)) as $ts
        | ($j | first_of(logger_keys)) as $logger
        | ($j | first_of(msg_keys)) as $msg
        | ($j | delpaths([(ts_keys + level_keys + logger_keys + msg_keys + ["color_message"])[] | [.]])) as $rest
        | "\(c("2"))\($ts)\(reset) "
          + "\(c($lv | level_color))\($lv | ascii_upcase | . + " " * ([5 - length, 0] | max))\(reset) "
          + (if $logger != "" then "\(c("36"))\($logger)\(reset): " else "" end)
          + $msg
          + (if $extra == "1" and ($rest | length) > 0 then "  \(c("2"))\($rest | tojson)\(reset)" else "" end)
      end
  elif $level != "" then empty          # filtering by level: drop non-JSON lines
  else $line
  end
