#!/bin/bash
# Every screen that is laid over the game can be left: with Esc, with E, with B on a controller and by clicking "Esc Close".
# Drives the real game without a window, against a real server.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24645}
$G --headless --path . -- --server --port $PORT --data $D --admin lea,rob > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
# leave <what> <line that opens it> <what is true then> <ways out: keys, "pad", "click:<words>">
# also: a line that is run once it is open; then: what has to be true after that
leave() {
  local what=$1 open=$2 is=$3; shift 3
  for way in "$@"; do
    echo "$open"; echo "until $is"; echo "wait 0.3"
    [ -n "$also" ] && { echo "gd $also"; echo "wait 0.1"; }
    echo "check $what opens :: $is and (${then:-true})"
    case $way in
      pad) echo "pad b" ;;
      click:*) echo "push ${way#click:}" ;;
      *) echo "key $way" ;;
    esac
    echo "wait 0.3"
    echo "check $what closes with $way :: c.menu == null and ui.name_ == '' and c.playing() and not c.mouse_is_free :: [c.menu, ui.name_, c.state]"
    echo "gd c.show_menu(null)"; echo "gd ui.close()"; echo "wait 0.15"
  done
}
begin() {
  cat <<X
until c.state in ['choose','story','play']
wait 0.3
act start ['earth']
until c.state in ['intro','play']
gd c.cine.set('t',99.0)
gd c.intro_done()
gd c.cine.reset()
gd c.opt.set('cine', false)
until c.playing()
cmd gamemode creative
X
}
{ begin
  cat <<X
cmd tp earth 0 64000
until abs(v.absolute(p.l)[2] - 64000) < 9 and c.playing()
cmd fill -6 139 63994 6 139 64006 stone
cmd fill -6 140 63994 6 146 64006 air
cmd tp 0.5 140.1 64000.5
wait 0.6
cmd fill 0 140 63998 0 140 63998 trade_counter
cmd fill 2 140 63998 2 140 63998 oak_sign
wait 0.6
X
  leave "a screen that forgot about it" "gd c.show_menu(c.page())" "c.menu != null" Escape pad
  stall="act use [0,140,63998]"; own="shows('StallView')"
  then="c.menu.d.mine and c.menu.page == 'goods'" leave "one's own stall" "$stall" "$own" Escape E pad click:Close
  echo "cmd give Lea bread 5"; echo "until c.inv.count(null) < c.inv.size()"
  also="[c.menu.set('pick', 0), c.menu.fill()]" then="c.menu.pick == 0" leave "the stall with something from the bag chosen" "$stall" "$own" Escape E pad
  also="c.menu.show_page('wants')" then="c.menu.page == 'wants'" leave "what the stall looks for" "$stall" "$own" Escape E pad click:Close
  also="[c.menu.show_page('wants'), write_first()]" then="writes()" leave "the stall while typing what to look for" "$stall" "$own" Escape pad click:Close
  also="[c.menu.show_page('wants'), c.menu.set('want', 'bread'), c.menu.fill()]" then="c.menu.want == 'bread'" leave "the stall with something chosen to look for" "$stall" "$own" Escape E pad
  also="c.menu.show_page('meals')" then="c.menu.page == 'meals'" leave "the meals of the stall" "$stall" "$own" Escape E pad click:Close
  also="c.menu.show_page('more')" then="c.menu.page == 'more'" leave "the name of the stall" "$stall" "$own" Escape E pad click:Close
  also="[c.menu.show_page('more'), write_first()]" then="writes()" leave "the stall while typing its name" "$stall" "$own" Escape pad click:Close
  leave "a sign" "act use [2,140,63998]" "shows('SignView')" Escape pad click:Done
  leave "the wardrobe" "gd c.part('wardrobe').shop('wardrobe')" "shows('Closet')" Escape E pad click:Close
  leave "the clothes shop" "gd c.part('wardrobe').shop('clothes')" "shows('Closet')" Escape pad
} > $D/one.txt
{ begin
  for q in smith:earth_caravan_town tavern:earth_little_harrow miner:earth_last_chance mechanic:earth_ski_town gems:earth_caravan_town; do
    leave "the ${q%%:*}" "cmd shop ${q%%:*} ${q##*:}" "shows('ShopView')" Escape E pad click:Close
  done
  for q in orders:miner:earth_last_chance contracts:miner:earth_last_chance meal:tavern:earth_little_harrow round:tavern:earth_little_harrow room:tavern:earth_little_harrow repair:smith:earth_caravan_town; do
    IFS=: read page shop town <<< "$q"
    also="c.menu.show_page('$page')" then="c.menu.page == '$page'" leave "the page $page" "cmd shop $shop $town" "shows('ShopView')" Escape pad
  done
  echo "cmd tp meridian"; echo "until c.part('guide').can()"; echo "wait 1"
  leave "the station guide" "key F3" "ui.name_ == 'guide'" Escape pad
  leave "the Exchange" "gd ui.open_exchange({'sold': 0})" "ui.name_ == 'exchange'" Escape E pad
  leave "the inventory" "gd ui.open('bag')" "ui.name_ == 'bag'" Escape E pad
  leave "the shelf with parts" "gd [c.part('jobs').set('shelf', ['fuse', 'coil', 'valve']), ui.open('jobrack')]" "ui.name_ == 'jobrack'" Escape E pad
  # a service at the counter: the first press goes back to the shop, the second one leaves
  leave "the barber's chair" "cmd shop barber earth_little_harrow" "shows('Salon')" Escape E pad click:Done
  leave "the menu of a restaurant" "gd c.part('dine').show_menu('earth_table_ski_town')" "shows('DishView')" Escape E pad click:Close
  for q in fitting:tailor:Closet; do
    IFS=: read what shop kind <<< "$q"
    for way in "key Escape" "pad b" "push Back"; do
      echo "cmd shop $shop earth_little_harrow"; echo "until shows('ShopView')"; echo "wait 0.3"
      echo "gd c.part('wardrobe').service(c.part('trade').stand, '$what')"
      echo "until shows('$kind')"; echo "wait 0.35"; echo "check the $shop's $what opens :: shows('$kind')"
      echo "$way"; echo "wait 0.4"; echo "check $way goes back to the counter :: shows('ShopView') :: [c.menu]"
      echo "${way/Back/Close}"; echo "wait 0.4"; echo "check and out of the shop :: c.menu == null and c.playing() :: [c.menu]"
      echo "gd c.show_menu(null)"; echo "wait 0.2"
    done
  done
} > $D/two.txt
play() { XDG_DATA_HOME=$D/$1 GLOBE_PLAYER_NAME=$2 timeout ${T:-180} $G --headless --path . -- --film $D/$1.txt --patience 6 --shots $D --join 127.0.0.1:$PORT > $D/$1.log 2>&1; }
play one Lea & a=$!; play two Rob & b=$!; wait $a $b
kill $S; wait $S 2>/dev/null
grep -h "^ok\|^FAIL\|SCRIPT ERROR\|film:" $D/{one,two}.log | cut -c1-200
grep -h -A2 "ERROR" $D/server.log | head
want=$(cat $D/{one,two}.txt | grep -c "^check")
[ $(cat $D/{one,two}.log | grep -c "^ok") = $want ] && ! grep -q "^FAIL\|SCRIPT ERROR" $D/{one,two,server}.log && echo "CLOSE PASSED ($want)" || { echo "CLOSE FAILED ($D), wanted $want"; exit 1; }
