#!/bin/bash
commitwork=0
showstat=0
help=0
while getopts csh flag; do
  case "${flag}" in
    c) commitwork=1;;
    s) showstat=1;;
    h) help=1;;
  esac
done

if [ $commitwork -eq 0  ] && [ $showstat -eq 0 ]; then
  help=1;
  commitwork=1;
  showstat=1;
fi

if [ $help -gt 0  ]; then
  echo -e "Log your work:"
  echo -e "=============="
  echo -e "  -c\tcommit todays work to the worklog dir"
  echo -e "  -s\tshow statistics from worklog dir"
  echo -e "  -h\tshow this help"
  echo -e "Default is doing all of this (help and working)"
  echo ""
fi

# log current date
if [ $commitwork -gt 0 ]; then
  cur_date=$(date +"%Y%m%d")
  cf=./worklog/${cur_date}.txt
  echo "Current wordcounts:" > $cf
  echo "------------------------------------------------------------" >> $cf
  wc -w md/*.md >> $cf
  echo -e "\e[01;96m[work logged for $cur_date]\e[0m\n"
fi

if [ $showstat -gt 0 ]; then
  # print whole statistic
  let total=0
  let foo=0
  printf "\e[1;37;44m%12s%20s%20s\e[0m\n" "DATE" "TOTAL" "NEW WORDS"
  for cf in ./worklog/*.txt; do
    tw=$(tail -n 1 $cf | sed -e "s/^ *//" | cut -d" " -f1)
    cd=${cf:10:8}
    let nw=tw-total
    let total=tw
    if ((foo)); then
      color="\e[1;100m"
    else
      color="\e[1m"
    fi
    let foo^=1
    printf "${color}%12s\e[32m%20d\e[93m%20d\e[0m\n" $cd $tw $nw
  done
fi

  
