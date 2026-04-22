#!/bin/bash

cleanup () {
 printf '\e[?1000l\e[?1006l' # disable mouse tracking
 while IFS= read -r -t 0.005 -n 1 _; do :; done # drain any spurious mouse input

 # restore terminal normality
 printf "%s%s" "$curnorm"

 stty sane
 printf '\e[%d;1H' $LINES
 exit 0
}

logger () {
 echo "$*" >> /tmp/ship.log
}

inrange () {
 local -i min=$1 max=$2 i
 shift 2
 for i in $* ; do
    (( i > max || i < min )) && return 1
 done
 return 0
}

clearsquare () {
 local -i tx=$1 ty=$2 mod
 local -n cgrid=$3

 (( cgrid["$tx,$ty"] > 0 )) && return 1

 for mod in -1 1; do
    (( cgrid["$((tx+mod)),$ty"] > 0 )) && return 1
    (( cgrid["$tx,$((ty+mod))"] > 0 )) && return 1
 done
 return 0
} 
 
hitship () {
 local -n cellv=$1 grid=$2 hdamx=$3 hdamy=$4 sunkctr=$8
 local -i x=$5 y=$6 offs=$7

 cellv=${grid["$x,$y"]}
 hdamx[cellv]+="$x"
 hdamy[cellv]+="$y"
 if (( ${#hdamx[cellv]} == ( cellv % 10 ) )); then # SUNK
    sinkship $offs $cellv hdamx hdamy grid
    logger sunkctr : $sunkctr
    (( ++sunkctr == 5 )) && return 1
 else
    cellput $offs $x $y "🔥"        
 fi
 return 0
}

placeship () {
 local -n gr=$1
 local -i st=$2 sh=$3 vect x y cnt
 local -i len=$((sh % 10)) stvect cnt
 local placecells= crd

 while : ; do
    (( vect = RANDOM % 4 ))
    (( stvect = vect ))
    
    while : ; do
       (( x = st % 10, y = st / 10 ))

       for ((cnt=0; cnt<len; cnt++)); do
          if ! inrange 0 9 $x $y || ! clearsquare $x $y gr ; then
             break # hit an out of bounds, try the next direction
          else
             placecells+=" $x,$y"
             (( x+=xmult[vect], y+=ymult[vect] ))
          fi
       done

       if (( cnt == len )); then
          # actually place the ship in recorded cells
          for crd in $placecells; do
             gr["$crd"]=$sh
          done
          return 0
       else
          placecells=""
       fi
    
       (( vect=(vect+1) % 4 ))
       if (( vect == stvect )); then
          # break, we've done 4 directions
          break
       fi
    done
    (( st = (st + 9) % 100 ))
 done
}

cellput () {
 local -i offset=$1 x=$2 y=$3
 local char=$4 seq
 printf -v seq '\e[%d;%dH%s' "$((y + offset))" "$((x * 2 + 2))" "$char"
 if (( $# == 5 )); then
    local -n buffer=$5
    buffer+="$seq"
 else
    printf '%s' "$seq"
 fi
}

placefleet () {
 local -i start ship
 local -n grid=$1
 grid=()
 for ship in 5 4 13 23 2 ; do
    (( start = RANDOM % 100 ))
    placeship grid $start $ship
 done
}

getclick () {
 local -n mb=$1 mx=$2 my=$3
 local ev ch

 while : ; do
    ev=
    while IFS= read -rsn1 ch; do
       ev+="$ch"
       [[ $ch == [Mm] ]] && break
    done
    [[ ${ev: -1} == M ]] && break
 done

 [[ $ev =~ $re ]]

 (( mb = BASH_REMATCH[1], mx = BASH_REMATCH[2], my = BASH_REMATCH[3] ))

 # swallow the user's release
 if (( mb < 64 )); then
    while IFS= read -rsn1 ch; do
       ev+="$ch"
       [[ $ch == m ]] && break
    done
 fi
}

sinkship () {
 local -i i off=$1 cval=$2 tmod clx cly dx dy
 local -n darrx=$3 darry=$4 # damage array
 local -n sgrid=$5
 local cllist= co death=

 for ((i=0; i<${#darrx[cval]}; i++)); do
    (( dx=${darrx[cval]:i:1}, dy=${darry[cval]:i:1} ))
    cellput $off $dx $dy "❌" death
    # write the adjacent squares as if already used, since it makes no sense to aim there
    if (( off == 13)); then # only for the player's grid
       for tmod in -1 1 ; do
          (( clx=dx+tmod, cly=dy+tmod ))
          inrange 0 9 $clx && [[ ! -v sgrid["$clx,$dy"] ]] && cllist+=" $clx,$dy"
          inrange 0 9 $cly && [[ ! -v sgrid["$dx,$cly"] ]] && cllist+=" $dx,$cly"
       done
       for co in $cllist ; do
          (( sgrid["$co"]=-1 ))
       done
    fi
 done
 printf '%s' "$death"
 (( cnt++ ))
 (( off == 13 )) && AIMODE=hunt # global
}

findlinehit () {
 local -n lgrid=$1 fx=$2 fy=$3
 local -i lx=$4 ly=$5 i j mod shipid=$8
 local -n darrx=$6 darry=$7
 local damx damy
 declare -p pldamx >> /tmp/ship.log
 declare -p pldamy >> /tmp/ship.log

 if [[ $ORIENT == alongx ]]; then
    damx=${darrx[shipid]}
    for ((j=0; j<${#damx}; j++)); do
       (( i = ${damx:j:1} ))
       for mod in -1 1; do
          if (( lgrid["$((i+mod)),$ly"] != -1 )) && inrange 0 9 $((i+mod)) ; then
             (( fx=i+mod ))
             return
          fi
       done
    done
 else # alongy
    damy=${darry[shipid]}
    for ((j=0; j<${#damy}; j++)); do
       (( i = ${damy:j:1} ))
       for mod in -1 1; do
          if (( lgrid["$lx,$((i+mod))"] != -1 )) && inrange 0 9 $((i+mod)) ; then
             (( fy=i+mod ))
             return
          fi
       done
    done
 fi
}

findnexthit () {
 local -n fgrid=$1 fx=$2 fy=$3
 local -i lx=$4 ly=$5 tmpx tmpy xi yi

 (( fy = ly ))
 for xi in -1 1 ; do
    (( tmpx = lx+xi ))
    if inrange 0 9 $tmpx && (( fgrid["$tmpx,$ly"] != -1 )); then
       (( fx = tmpx ))
       return
    fi
 done

 (( fx = lx ))
 for yi in -1 1 ; do
    (( tmpy = ly+yi ))
    if inrange 0 9 $tmpy && (( fgrid["$lx,$tmpy"] != -1 )); then
       (( fy = tmpy ))
       return
    fi
 done
}

highscore () {
 local scorefile=$HOME/.bashshipsscore
 local -i n sc=$1
 if [[ -e $scorefile ]]; then
    n=$(<"$scorefile")
    if (( sc < n || n == 0 )); then
       printf "\e[7;23HＮＥＷ ＨＩＧＨ　ＳＣＯＲＥ!"
       printf '%s\n' "$sc" > "$scorefile"
    fi
 fi
}

dispplgrid () {
 local -i y x
 local -n gr=$1
 local buf=
 buf+=$'\e[13;1H'
 for ((y=0; y<10; y++)); do
    buf+=" "
    for ((x=0; x<10; x++)); do
       if [[ -v gr["$x,$y"] ]]; then
          case ${gr["$x,$y"]} in
             5 ) buf+="🟩" ;;
             4 ) buf+="🟪" ;;
         23|13 ) buf+="🟧" ;;
             2 ) buf+="🟨"
          esac
       else
          buf+="⬛"
       fi 
    done
    buf+=$'\n'
 done
 printf '%s' "$buf"
}

dblint () {
 local s=$1 out= ch cp i
 for ((i=0; i<${#s}; i++)); do
    ch=${s:i:1}
    printf -v cp '%04X' $((0xFF10 + ch))
    out+="\\u$cp"
 done
 printf '%b' "$out"
}

printout () {
 local -n pgrid=$1
 local -i px py

 for py in {0..9}; do
    for px in {0..9}; do
       if [[ ! -v pgrid["$px,$py"] ]]; then
          printf "%3s" "."
       else
          printf "%3d" ${pgrid["$px,$py"]}
       fi
    done
    printf "\n"   
 done >> /tmp/ship.log
}

### MAIN ###

curoff=$'\e[?25l'   # hide cursor
curnorm=$'\e[?25h'  # show cursor
declare -r re=$'\x1b\\[<([0-9]+);([0-9]+);([0-9]+)M'

printf "%s" "$curoff"
printf '\033[2J\033[H' # clear

# mouse reporting
printf '\e[?1000h\e[?1006h'

trap cleanup EXIT INT

printf '\e[2;1H'

declare -ira ymult=(-1 0 1 0)
declare -ira xmult=(0 1 0 -1)
declare -a pldamx pudamx
declare -a pldamy pudamy
declare -A plgrid putergrid
declare -i vb vx vy cellval shots=0 sunkp=0 sunkc=0 lastx lasty tmod plshipid
declare ORIENT co AIMODE=hunt

for i in {0..9}; do
   printf " ⬛⬛⬛⬛⬛⬛⬛⬛⬛⬛\n"
done
printf "\n"

placefleet putergrid
placefleet plgrid
dispplgrid plgrid

while : ; do
   ((shots++))
   # get legitimate target grid address
   while : ; do
      getclick vb vx vy
      if (( vb == 0 )) && inrange 2 21 $vx && inrange 2 11 $vy ; then
         (( gx=(vx-2)/2, gy=vy-2 )) # grid xy
         [[ ${putergrid["$gx,$gy"]} != -1 ]] && break
      elif (( vb == 2 && shots < 2 )); then
         placefleet plgrid
         dispplgrid plgrid
      fi
   done

   if [[ ! -v putergrid["$gx,$gy"] ]]; then # splash
      cellput 2 $gx $gy "🟦"
   else # must have hit a ship
      hitship cellval putergrid pudamx pudamy $gx $gy 2 sunkc || break
   fi
   putergrid["$gx,$gy"]=-1

   ## computer's turn!
   case $AIMODE in
          hunt ) # get legitimate target grid address
                 (( ind =  RANDOM % 100 )) 
                 while : ; do
                    (( sx = ind % 10, sy = ind / 10 ))
                    [[ ${plgrid["$sx,$sy"]} != -1 ]] && break
                    ind=$(( (ind + 9) % 100 ))
                 done ;;
        onehit ) findnexthit plgrid sx sy $lastx $lasty ;;
      linefind ) findlinehit plgrid sx sy $lastx $lasty pldamx pldamy $plshipid
   esac

   if [[ ! -v plgrid["$sx,$sy"] ]]; then # splash
      cellput 13 $sx $sy "🟦"
   else # must have hit a ship
      if [[ $AIMODE == hunt ]]; then
         AIMODE=onehit
      elif [[ $AIMODE == onehit ]]; then # we found the 2nd ship square and orientation
         AIMODE=linefind
         (( sx == lastx )) && ORIENT=alongy || ORIENT=alongx
      fi

      (( lastx = sx, lasty = sy ))
      hitship plshipid plgrid pldamx pldamy $sx $sy 13 sunkp || break
   fi
   plgrid["$sx,$sy"]=-1 # register shot square
done

printf '\e[3;23H'
if (( sunkp == 5 )); then
   printf "ＥＮＥＭＹ　ＷＩＮＳ!\e[4;23HＹＯＵＲ　ＦＬＥＥＴ　ＨＡＳ　ＢＥＥＮ　ＳＵＮＫ"
else
   printf "ＹＯＵ　ＷＩＮ!\e[4;23HＥＮＥＭＹ　ＦＬＥＥＴ　ＤＥＳＴＲＯＹＥＤ"
   highscore $shots
fi

printf "\e[5;23HＩＮ "
dblint $shots
printf " ＳＨＯＴＳ"

exit 0
