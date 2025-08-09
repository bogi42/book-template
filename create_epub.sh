#!/bin/bash
IFS="" # dont separate at spaces, because titles have spaces
chapters=()
titles=()
cover=()
frontmatter=()
ftitles=()
backmatter=()
btitles=()
# file name is derived from the working directory, unless provided as parameter
if [ -z "$1" ]; then 
  EPUB=${PWD##*/}.epub
else 
  EPUB="$1"
fi
# if file exists, delete if 
if [ -e "$EPUB" ]; then
  rm $EPUB
fi

echo "building $EPUB:"
echo -n "- cleaning EPUB folder and populating with fixed content: "
if [ -e ./EPUB ]; then 
  rm -rf EPUB > /dev/null 2>&1 
fi
cp -r fixed EPUB > /dev/null 2>&1
echo "[done]"
# loop over md files, build the chapters array and output chapter files
echo "- building content files:"
for mdfile in md/*.md; do
 
  # calculate filename, and then id
  fn=${mdfile##*/}
  id=${fn%.*}
  # outputfile is EPUB/xhtml/ID.xhtml
  of=EPUB/xhtml/$id.xhtml
  # read title from md - it's the first line that starts with "# "
  title=$(grep "^# " $mdfile | head -n 1 | sed -e "s/[# ]*//")
  # find out if type is backmatter, bodymatter, frontmatter, or anything else 
  ttype=$(grep "^\[type\]:" $mdfile)
  if [ -z "$ttype" ]; then 
    mtype=bodymatter
    stype=chapter
  else
    mtype=$(echo $ttype | sed -e "s/.*: //")
    stype=$mtype
  fi
  echo -en "\t$mdfile -> $of "
  # if type is bodymatter, find the chapter title and add it to the list of chapters 
  if [ "$mtype" == "bodymatter" ]; then 
    chapters+=($id)
    titles+=($title)
  elif [ "$mtype" == "cover" ]; then
    cover+=($id)
  elif [ "$mtype" == "frontmatter" ]; then
    frontmatter+=($id)
    ftitles+=($title)
  elif [ "$mtype" == "backmatter" ]; then
    backmatter+=($id)
    btitles+=($title)
  fi
  # prepare file - part 1 of chapter
  cp templates/chapter.xhtml.1 $of
  # substitute ID, TYPE, and TITLE In the file
  sed -i -e "s@#TITLE#@$title@g" -e "s@#ID#@$id@g" -e "s@#TYPE#@$mtype@g" -e "s@#SUBTYPE#@$stype@g" $of
  # add generated code to file
  pandoc -f markdown-auto_identifiers -t html4 $mdfile >> $of 2> /dev/null
  # close the file
  cat templates/chapter.xhtml.2 >> $of
  # replace <hr /> tags with separator blocks
  echo "[done]"
done


# build navigation file
of=EPUB/xhtml/navigation.xhtml
echo -e "- build $of "
echo -en "\tpreface before chapters: "
cp templates/navigation.xhtml.1 $of
echo "[done]"
# build links for every content type
echo -en "\tlisting contents: "
for nr in "${!cover[@]}"; do 
  echo "cover: $nr"
  id=${cover[$nr]}
  title="Title page"
  echo "        <li id='$id' ><a href='$id.xhtml'>$title</a></li>" >> $of
done
for nr in "${!frontmatter[@]}"; do 
  id=${frontmatter[$nr]}
  title=${ftitles[$nr]}
  echo "        <li id='$id' ><a href='$id.xhtml'>$title</a></li>" >> $of
done
for nr in "${!chapters[@]}"; do
  id=${chapters[$nr]}
  title=${titles[$nr]}
  echo "        <li id='$id' ><a href='$id.xhtml'>$title</a></li>" >> $of
done
for nr in "${!backmatter[@]}"; do 
  id=${backmatter[$nr]}
  title=${btitles[$nr]}
  echo "        <li id='$id' ><a href='$id.xhtml'>$title</a></li>" >> $of
done
echo "[done]"
echo -en "\tbuilding landmarks: "
cat templates/navigation.xhtml.2 >> $of
if [ "${#cover[@]}" -gt 0 ]; then 
		echo "        <li><a epub:type='cover' href='${cover[0]}.xhtml'>Cover/Title Page</a></li>" >> $of
fi 
if [ "${#frontmatter[@]}" -gt 0 ]; then 
		echo "        <li><a epub:type='frontmatter' href='${frontmatter[0]}.xhtml'>${ftitles[0]}</a></li>" >> $of
fi 
echo "        <li><a epub:type='bodymatter' href='${chapters[0]}.xhtml'>${titles[0]}</a></li>" >> $of
if [ "${#backmatter[@]}" -gt 0 ]; then 
		echo "        <li><a epub:type='backmatter' href='${backmatter[0]}.xhtml'>${btitles[0]}</a></li>" >> $of
fi 
echo "[done]"
echo -en "\tclosing navigation: "
cat templates/navigation.xhtml.3 >> $of
echo "[done]"
echo "---[$of built]"

of=EPUB/novel.opf
echo -e "- build $of "
echo -en "\tcopy metadata: "
cp templates/novel.opf.1 $of
echo "[done]"
# replace timestamp 
echo -en "\treplacing timestamp for modification:"
ts=$(date +%Y-%m-%dT%H:%M:%SZ)
sed -i -e "s/#TIMESTAMP#/${ts}/" $of
echo "[done]"
# build items for contents
echo -en "\tintegrating all content: "
for id in "${cover[@]}"; do
  echo "    <item id='$id' href='xhtml/$id.xhtml' media-type='application/xhtml+xml' />" >> $of
done
for id in "${frontmatter[@]}"; do
  echo "    <item id='$id' href='xhtml/$id.xhtml' media-type='application/xhtml+xml' />" >> $of
done
for id in "${chapters[@]}"; do
  echo "    <item id='$id' href='xhtml/$id.xhtml' media-type='application/xhtml+xml' />" >> $of
done
for id in "${backmatter[@]}"; do
  echo "    <item id='$id' href='xhtml/$id.xhtml' media-type='application/xhtml+xml' />" >> $of
done
echo "[done]"
# close manifest, start spine
echo -en "\tclosing manifest, starting spine: "
cat templates/novel.opf.2 >> $of
echo "[done]"
# built spine itemref for every content
echo -en "\tlisting content in spine: "
for id in "${cover[@]}"; do
  echo "    <itemref idref='$id' />" >> $of
done
for id in "${frontmatter[@]}"; do
  echo "    <itemref idref='$id' />" >> $of
done
for id in "${chapters[@]}"; do
  echo "    <itemref idref='$id' />" >> $of
done
for id in "${backmatter[@]}"; do
  echo "    <itemref idref='$id' />" >> $of
done
echo "[done]"
# close spine and opf
echo -en "\tclosing spine: "
cat templates/novel.opf.3 >> $of
echo "[done]"
echo "---[$of built]"
echo -e "[ALL FILES GENERATED FROM MARKDOWN\n"

echo "- building epub file:"
if [ -f "$EPUB" ]; then 
  # delete old file
  rm "$EPUB"
fi
# mimetype without compression
# rename Mimetype so it stays the first file in the archive
echo -en "\t... mimetype: "
7z a $EPUB mimetype -mx 0 > /dev/null 2>&1
7z rn $EPUB mimetype "#mimetype" > /dev/null 2>&1
echo "[done]"
echo -en "\t... contents: "
# Inhalte hinzufügen
7z a $EPUB META-INF -mx9 > /dev/null 2>&1
7z a $EPUB EPUB -mx9 > /dev/null 2>&1
echo "[done]"
echo -en "\t... validate mimetype is first file: "
# Mimetype zurückbennen
7z rn $EPUB "#mimetype" mimetype > /dev/null 2>&1
echo "[done]"
echo -e "---[EPUB successfully generated]\n"
echo "- Now running epubcheck:"
java -jar ~/epubcheck-5.2.1/epubcheck.jar $EPUB
