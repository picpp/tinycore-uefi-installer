#!/bin/sh
# Sets up the qvwm window manager on Tiny Core Linux for user tc:
# start menu and desktop shortcuts for programs that exist, icons, the
# Tiny Core background and logo, 24-hour clock, no workspace pager.
# Writes ~/.qvwmrc, ~/.qvwm/images, ~/.X.d/background, ~/.X.d/volume
# and the volume helper ~/.local/bin/tc-volume.
# With the patched qvwm from the extension qvwm-flat it sets up the flat
# look instead of the Windows 95 look, with a light and a dark theme and
# the helper ~/.local/bin/tc-theme to switch between them.
# Run as user tc on the installed system. The desktop restarts with the
# next login; an existing ~/.qvwmrc is kept as ~/.qvwmrc.old.
SRC=/usr/local/share/qvwm/system.qvwmrc
IMG=$HOME/.qvwm/images
if [ ! -f $SRC ]; then
  echo "qvwm is not installed. Run: tce-load -wi qvwm"
  exit 1
fi
mkdir -p "$IMG"
[ -f ~/.qvwmrc ] && cp ~/.qvwmrc ~/.qvwmrc.old

# ---------------------------------------------------------------- icons
cat > "$IMG/folder32.xpm" << 'XPM_END'
/* XPM */
static char *folder32[] = {
"32 32 4 1",
". c None",
"Y c #B7950B",
"w c #FFFFFF",
"y c #F4D03F",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"...YYYYYYYYYYY..................",
"...YyyyyyyyyyY..................",
"...YyyyyyyyyyY..................",
"...YYYYYYYYYYYYYYYYYYYYYYYYYY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YwwwwwwwwwwwwwwwwwwwwwwwwY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YYYYYYYYYYYYYYYYYYYYYYYYYY...",
"................................",
"................................",
"................................",
"................................",
"................................"
};
XPM_END
cat > "$IMG/folder16.xpm" << 'XPM_END'
/* XPM */
static char *folder16[] = {
"16 16 3 1",
". c None",
"Y c #B7950B",
"y c #F4D03F",
"................",
"................",
"................",
".YYYYYY.........",
".YyyyyYYYYYYYY..",
".YyyyyyyyyyyyyY.",
".YyyyyyyyyyyyyY.",
".YyyyyyyyyyyyyY.",
".YyyyyyyyyyyyyY.",
".YyyyyyyyyyyyyY.",
".YyyyyyyyyyyyyY.",
".YyyyyyyyyyyyyY.",
".YyyyyyyyyyyyyY.",
"..YYYYYYYYYYYY..",
"................",
"................"
};
XPM_END
cat > "$IMG/globe32.xpm" << 'XPM_END'
/* XPM */
static char *globe32[] = {
"32 32 4 1",
". c None",
"B c #1A3F73",
"b c #2E6FBF",
"c c #7EC8E3",
"................................",
"................................",
"................................",
"................B...............",
"...........BBBBBBBBBBB..........",
"..........BBBBbbcbbBBBB.........",
"........BBBbbbbbcbbbbbBBB.......",
".......BBBbbbbbbcbbbbbbBBB......",
"......BBbbcbbbbbcbbbbbcbbBB.....",
"......BBbbcbbbbbcbbbbbcbbBB.....",
".....BBcccccccccccccccccccBB....",
"....BBbbbbcbbbbbcbbbbbcbbbbBB...",
"....BBbbbbcbbbbbcbbbbbcbbbbBB...",
"....BBbbbbcbbbbbcbbbbbcbbbbBB...",
"....BbbbbbcbbbbbcbbbbbcbbbbbB...",
"....BbbbbbcbbbbbcbbbbbcbbbbbB...",
"...BBcccccccccccccccccccccccBB..",
"....BbbbbbcbbbbbcbbbbbcbbbbbB...",
"....BbbbbbcbbbbbcbbbbbcbbbbbB...",
"....BBbbbbcbbbbbcbbbbbcbbbbBB...",
"....BBbbbbcbbbbbcbbbbbcbbbbBB...",
"....BBbbbbcbbbbbcbbbbbcbbbbBB...",
".....BBcccccccccccccccccccBB....",
"......BBbbcbbbbbcbbbbbcbbBB.....",
"......BBbbcbbbbbcbbbbbcbbBB.....",
".......BBBbbbbbbcbbbbbbBBB......",
"........BBBbbbbbcbbbbbBBB.......",
"..........BBBBbbcbbBBBB.........",
"...........BBBBBBBBBBB..........",
"................B...............",
"................................",
"................................"
};
XPM_END
cat > "$IMG/globe16.xpm" << 'XPM_END'
/* XPM */
static char *globe16[] = {
"16 16 4 1",
". c None",
"B c #1A3F73",
"b c #2E6FBF",
"c c #7EC8E3",
"................",
"................",
".....BBbBBB.....",
"....BbbbbbbBB...",
"...BbbbbbbbbbB..",
"..BbbcbbcbbcbB..",
"..BbbbbbbbbbbbB.",
"..bbbbbbbbbbbbB.",
"..BbbcbbcbbcbbB.",
"..BbbbbbbbbbbbB.",
"..BbbbbbbbbbbbB.",
"...BbcbbcbbccB..",
"...BbbbbbbbbB...",
"....BBbbbbbB....",
"......BBBBB.....",
"................"
};
XPM_END
cat > "$IMG/term32.xpm" << 'XPM_END'
/* XPM */
static char *term32[] = {
"32 32 5 1",
". c None",
"G c #707070",
"b c #2E6FBF",
"e c #39D353",
"n c #101820",
"................................",
"................................",
"................................",
"................................",
"................................",
"..GGGGGGGGGGGGGGGGGGGGGGGGGGGG..",
"..GbbbbbbbbbbbbbbbbbbbbbbbbbbG..",
"..GbbbbbbbbbbbbbbbbbbbbbbbbbbG..",
"..GGGGGGGGGGGGGGGGGGGGGGGGGGGG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GnnneennnnnnnnnnnnnnnnnnnnnG..",
"..GnnnneennnnnnnnnnnnnnnnnnnnG..",
"..GnnnnneennnnnnnnnnnnnnnnnnnG..",
"..GnnnnnneennnnnnnnnnnnnnnnnnG..",
"..GnnnnneennnnnnnnnnnnnnnnnnnG..",
"..GnnnneennnnnnnnnnnnnnnnnnnnG..",
"..GnnneennnnneeeeeeeennnnnnnnG..",
"..GnnnnnnnnnneeeeeeeennnnnnnnG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GGGGGGGGGGGGGGGGGGGGGGGGGGGG..",
"................................",
"................................",
"................................",
"................................",
"................................"
};
XPM_END
cat > "$IMG/term16.xpm" << 'XPM_END'
/* XPM */
static char *term16[] = {
"16 16 5 1",
". c None",
"G c #707070",
"b c #2E6FBF",
"e c #39D353",
"n c #101820",
"................",
"................",
".GGGGGGGGGGGGGG.",
".bbbbbbbbbbbbbb.",
".GGGGGGGGGGGGGG.",
".GnnnnnnnnnnnnG.",
".GnennnnnnnnnnG.",
".GnnennnnnnnnnG.",
".GnnennnnnnnnnG.",
".GnennneeennnnG.",
".GnnnnneeennnnG.",
".GnnnnnnnnnnnnG.",
".GnnnnnnnnnnnnG.",
".GGGGGGGGGGGGGG.",
"................",
"................"
};
XPM_END
cat > "$IMG/page32.xpm" << 'XPM_END'
/* XPM */
static char *page32[] = {
"32 32 3 1",
". c None",
"G c #707070",
"p c #F5F5F0",
"................................",
"................................",
"................................",
".......GGGGGGGGGGGGGGGGGG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppGGGGGGGGGGGGppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppGGGGGGGGGGGGppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppGGGGGGGGGGGGppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppGGGGGGGGGGGGppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppGGGGGGGGGGGGppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GGGGGGGGGGGGGGGGGG.......",
"................................",
"................................",
"................................"
};
XPM_END
cat > "$IMG/page16.xpm" << 'XPM_END'
/* XPM */
static char *page16[] = {
"16 16 3 1",
". c None",
"G c #707070",
"p c #F5F5F0",
"................",
"....GGGGGGGG....",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"....GGGGGGGG....",
"................"
};
XPM_END
cat > "$IMG/gear32.xpm" << 'XPM_END'
/* XPM */
static char *gear32[] = {
"32 32 4 1",
". c None",
"G c #707070",
"g c #C0C0C0",
"w c #FFFFFF",
"................................",
"................................",
"..............GGGGG.............",
"..............GgggG.............",
"..............GgggG.............",
"..............GgggG.............",
"............GGGGGGGGG...........",
"..........GGGGgggggGGGG.........",
".........GGGgggggggggGGG........",
"........GGgggggggggggggGG.......",
".......GGgggggggggggggggGG......",
".......GGgggggggggggggggGG......",
"......GGggggggggGggggggggGG.....",
"......GGggggggGGGGGggggggGG.....",
"..GGGGGggggggGGwwwGGggggggGGGGG.",
"..GgggGggggggGwwwwwGggggggGgggG.",
"..GgggGgggggGGwwwwwGGgggggGgggG.",
"..GgggGggggggGwwwwwGggggggGgggG.",
"..GGGGGggggggGGwwwGGggggggGGGGG.",
"......GGggggggGGGGGggggggGG.....",
"......GGggggggggGggggggggGG.....",
".......GGgggggggggggggggGG......",
".......GGgggggggggggggggGG......",
"........GGgggggggggggggGG.......",
".........GGGgggggggggGGG........",
"..........GGGGgggggGGGG.........",
"............GGGGGGGGG...........",
"..............GgggG.............",
"..............GgggG.............",
"..............GgggG.............",
"..............GGGGG.............",
"................................"
};
XPM_END
cat > "$IMG/gear16.xpm" << 'XPM_END'
/* XPM */
static char *gear16[] = {
"16 16 4 1",
". c None",
"G c #707070",
"g c #C0C0C0",
"w c #FFFFFF",
"................",
".......GGG......",
".......GgG......",
".....GGGGGG.....",
"....GGgggggG....",
"...GGgggggggG...",
"...GgggGGgggGG..",
".GGGggGwwGgggGGG",
".GgGggGwwGgggGgG",
".GGGgggGGGgggGG.",
"...GggggggggG...",
"....GgggggggG...",
".....GGgggGG....",
"......GGGG......",
".......GgG......",
".......GG......."
};
XPM_END
cat > "$IMG/app32.xpm" << 'XPM_END'
/* XPM */
static char *app32[] = {
"32 32 5 1",
". c None",
"B c #1A3F73",
"G c #707070",
"b c #2E6FBF",
"w c #FFFFFF",
"................................",
"................................",
"................................",
"................................",
"................................",
"...BBBBBBBBBBBBBBBBBBBBBBBBBB...",
"...BbbbbbbbbbbbbbbbbbbbbbbbbB...",
"...BbbbbbbbbbbbbbbbbbbbbbbbbB...",
"...BbbbbbbbbbbbbbbbbbbbbbbbbB...",
"...BBBBBBBBBBBBBBBBBBBBBBBBBB...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GGGGGGGGGGGGGGGGGGGGGGGGGG...",
"................................",
"................................",
"................................",
"................................",
"................................"
};
XPM_END
cat > "$IMG/app16.xpm" << 'XPM_END'
/* XPM */
static char *app16[] = {
"16 16 5 1",
". c None",
"B c #1A3F73",
"G c #707070",
"b c #2E6FBF",
"w c #FFFFFF",
"................",
"................",
"..BBBBBBBBBBBB..",
".BbbbbbbbbbbbbB.",
".BbbbbbbbbbbbbB.",
".GwwwwwwwwwwwwG.",
".GwwwwwwwwwwwwG.",
".GwwwwwwwwwwwwG.",
".GwwwwwwwwwwwwG.",
".GwwwwwwwwwwwwG.",
".GwwwwwwwwwwwwG.",
".GwwwwwwwwwwwwG.",
".GwwwwwwwwwwwwG.",
"..GGGGGGGGGGGG..",
"................",
"................"
};
XPM_END
cat > "$IMG/power32.xpm" << 'XPM_END'
/* XPM */
static char *power32[] = {
"32 32 4 1",
". c None",
"k c #000000",
"r c #D03020",
"w c #FFFFFF",
"................................",
"................................",
"................................",
".............rrrrrrr............",
".............rrwwwrr............",
".............rrwwwrr............",
"............krrwwwrrk...........",
"..........kkkrrwwwrrkkk.........",
".........kkrrrrwwwrrrrkk........",
"........kkrrrrrwwwrrrrrkk.......",
".......kkrrrrrrwwwrrrrrrkk......",
"......kkrrrrrrrwwwrrrrrrrkk.....",
"......krrrrrwrrwwwrrwrrrrrk.....",
".....kkrrrrwwrrwwwrrwwrrrrkk....",
".....kkrrrwwrrrwwwrrrwwrrrkk....",
".....krrrrwwrrrwwwrrrwwrrrrk....",
".....krrrrwwrrrwwwrrrwwrrrrk....",
"....kkrrrwwrrrrrrrrrrrwwrrrkk...",
".....krrrrwwrrrrrrrrrwwrrrrk....",
".....krrrrwwrrrrrrrrrwwrrrrk....",
".....kkrrrwwrrrrrrrrrwwrrrkk....",
".....kkrrrrwwrrrrrrrwwrrrrkk....",
"......krrrrrwwwwrwwwwrrrrrk.....",
"......kkrrrrrwwwwwwwrrrrrkk.....",
".......kkrrrrrrrwrrrrrrrkk......",
"........kkrrrrrrrrrrrrrkk.......",
".........kkrrrrrrrrrrrkk........",
"..........kkkkrrrrrkkkk.........",
"............kkkkkkkkk...........",
"................k...............",
"................................",
"................................"
};
XPM_END
cat > "$IMG/power16.xpm" << 'XPM_END'
/* XPM */
static char *power16[] = {
"16 16 4 1",
". c None",
"k c #000000",
"r c #D03020",
"w c #FFFFFF",
"................",
".......rrr......",
"......rwwr......",
".....kkwwrk.....",
"....krrwwrrk....",
"...krrrwwrrrk...",
"...krrwwwrwrrk..",
"..krrwrwwrwwrk..",
"..krrwrrwrrwrk..",
"..krrwrrrrwwrk..",
"..kkrwrrrrwrrk..",
"...krrwwwwrrrk..",
"....krrrrrrrk...",
".....kkrrrkk....",
"......kkkk......",
"................"
};
XPM_END
cat > "$IMG/box32.xpm" << 'XPM_END'
/* XPM */
static char *box32[] = {
"32 32 5 1",
". c None",
"G c #707070",
"Y c #B7950B",
"p c #F5F5F0",
"y c #F4D03F",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"....YYYYYYYYYYGGGGYYYYYYYYYY....",
"....YYYYYYYYYYGppGYYYYYYYYYY....",
"....YYYYYYYYYYGppGYYYYYYYYYY....",
"....YYYYYYYYYYGppGYYYYYYYYYY....",
"....YYYYYYYYYYGppGYYYYYYYYYY....",
"....YyyyyyyyyyGppGyyyyyyyyyY....",
"....YyyyyyyyyyGppGyyyyyyyyyY....",
"....YyyyyyyyyyGppGyyyyyyyyyY....",
"....YyyyyyyyyyGppGyyyyyyyyyY....",
"....YyyyyyyyyyGppGyyyyyyyyyY....",
"....YyyyyyyyyyGGGGyyyyyyyyyY....",
"....YyyyyyyyyyyyyyyyyyyyyyyY....",
"....YyyyyyyyyyyyyyyyyyyyyyyY....",
"....YyyyyyyyyyyyyyyyyyyyyyyY....",
"....YyyyyyyyyyyyyyyyyyyyyyyY....",
"....YyyyyyyyyyyyyyyyyyyyyyyY....",
"....YyyyyyyyyyyyyyyyyyyyyyyY....",
"....YYYYYYYYYYYYYYYYYYYYYYYY....",
"................................",
"................................",
"................................",
"................................"
};
XPM_END
cat > "$IMG/box16.xpm" << 'XPM_END'
/* XPM */
static char *box16[] = {
"16 16 5 1",
". c None",
"G c #707070",
"Y c #B7950B",
"p c #F5F5F0",
"y c #F4D03F",
"................",
"................",
"................",
"................",
"................",
"..YYYYYGGYYYYY..",
"..YYYYYppYYYYY..",
"..YYYYYppYYYYY..",
"..Yyyyyppyyyyy..",
"..Yyyyyppyyyyy..",
"..Yyyyyyyyyyyy..",
"..Yyyyyyyyyyyy..",
"..Yyyyyyyyyyyy..",
"..YyyyyyyyyyyY..",
"................",
"................"
};
XPM_END
cat > "$IMG/run32.xpm" << 'XPM_END'
/* XPM */
static char *run32[] = {
"32 32 5 1",
". c None",
"G c #707070",
"b c #2E6FBF",
"k c #000000",
"w c #FFFFFF",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"..GGGGGGGGGGGGGGGGGGGGGGGGGGGG..",
"..GwwwwwwwwwwwwwwwwwwwwwwwwwwG..",
"..GwwwwwwwwwwwwwwwwwwwwwwwwwwG..",
"..GwwwwwwwwwwwwwwwwwbwwwwbwwwG..",
"..GwwwwwwwwwwwwwwwwwbbwwbbwwwG..",
"..GwwkkwwwwwwwwwwwwwbbbbbbwwwG..",
"..GwwkkwwwwwwwwwwwwwbbbbbbwwwG..",
"..GwwkkwwwwwwwwwwwwwbbbbbbwwwG..",
"..GwwwwwwwwwwwwwwwwwbbwwbbwwwG..",
"..GwwwwwwwwwwwwwwwwwbwwwwbwwwG..",
"..GwwwwwwwwwwwwwwwwwwwwwwwwwwG..",
"..GwwwwwwwwwwwwwwwwwwwwwwwwwwG..",
"..GGGGGGGGGGGGGGGGGGGGGGGGGGGG..",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................"
};
XPM_END
cat > "$IMG/run16.xpm" << 'XPM_END'
/* XPM */
static char *run16[] = {
"16 16 5 1",
". c None",
"G c #707070",
"b c #2E6FBF",
"k c #000000",
"w c #FFFFFF",
"................",
"................",
"................",
"................",
"................",
".GGGGGGGGGGGGGG.",
".GwwwwwwwwwwwwG.",
".GwwwwwwwwbbbwG.",
".GkwwwwwwwbbbwG.",
".GwwwwwwwwbwbwG.",
".GwwwwwwwwwwwwG.",
".GGGGGGGGGGGGGG.",
"................",
"................",
"................",
"................"
};
XPM_END

# Tiny Core's sphere, drawn from its own icon core.png, for the Start button.
cat > "$IMG/tclogo16.xpm" << 'XPM_END'
/* XPM */
static char *tclogo16[] = {
"16 16 11 1",
". c None",
"a c #303030",
"b c #484848",
"c c #606060",
"d c #C0C0C0",
"e c #787878",
"f c #789090",
"g c #A8A8A8",
"h c #909090",
"i c #D8D8D8",
"j c #A8A890",
".......aaa......",
"....bbbbbbba....",
"...bbccccccbbd..",
"..bcceeefeecdg..",
".bceehhgghhdgba.",
".bcehggddgggecb.",
"abcehgdidgghecba",
"abchgdiiggdghcba",
"abehgdiggidghcba",
"abcejgggidghecba",
".bcehggdddghecb.",
".bbcgghggghecbb.",
".abggehhheeccb..",
"..ggccceccccb...",
"...bbbbccbbb....",
".....aaaaa......"
};
XPM_END

# ---------------------------------------------------------------- settings
# The images that come with qvwm go into the same folder, so one path is enough.
cp /usr/local/share/qvwm/images/* "$IMG/" 2> /dev/null
# Own copy of the default theme, with default icons that exist.
# The Start button shows the default icon, so that is the Tiny Core sphere.
sed -e 's/^DefaultIcon[[:space:]].*/DefaultIcon = "tclogo16.xpm"/' \
    -e 's/^DefaultLargeIcon[[:space:]].*/DefaultLargeIcon = "app32.xpm"/' \
    -e 's/^DefaultShortcutIcon[[:space:]].*/DefaultShortcutIcon = "app32.xpm"/' \
    -e '/qvwmdesk\.ani/d' \
    /usr/local/share/qvwm/default.qvwm-theme > "$HOME/.qvwm/default.qvwm-theme"

# Tiny Core paints its background right after the window manager starts, and
# qvwm then paints over it. Paint it once more a few seconds later.
mkdir -p ~/.X.d
printf '(sleep 4; [ -x "$HOME/.setbackground" ] && "$HOME/.setbackground") &\n' > ~/.X.d/background

# ---------------------------------------------------------------- volume
# Volume control for the start menu. It works on the default sound card and
# finds the playback control by itself. The level is remembered in
# ~/.tc-volume and set again whenever the desktop starts; without a
# remembered level it starts at 50 %, because some sound chips start very loud.
mkdir -p ~/.local/bin
cat > ~/.local/bin/tc-volume << 'VOL_END'
#!/bin/sh
# tc-volume up | down | mute | restore | mixer
CTL=""
for c in HP Master Headphone PCM Speaker; do
  if amixer sget "$c" 2> /dev/null | grep -q pvolume; then CTL=$c; break; fi
done
if [ -z "$CTL" ]; then exit 1; fi
S=$HOME/.tc-volume
now() { amixer sget "$CTL" | sed -n 's/.*Playback \([0-9][0-9]*\) \[.*/\1/p' | head -n 1; }
case "$1" in
  up)   amixer -q sset "$CTL" 5%+; now > "$S" ;;
  down) amixer -q sset "$CTL" 5%-; now > "$S" ;;
  mute)
    V=$(now)
    if [ "$V" != 0 ]; then
      echo "$V" > "$S"; amixer -q sset "$CTL" 0
    else
      amixer -q sset "$CTL" "$(cat "$S" 2> /dev/null || echo 50%)"
    fi ;;
  restore)
    V=$(cat "$S" 2> /dev/null || true)
    case "$V" in ""|0) V=50% ;; esac
    amixer -q sset "$CTL" "$V" ;;
  mixer) exec aterm -T Volume -e alsamixer -V playback ;;
  *) echo "usage: tc-volume up|down|mute|restore|mixer"; exit 1 ;;
esac
VOL_END
chmod 755 ~/.local/bin/tc-volume
printf '(sleep 6; "$HOME/.local/bin/tc-volume" restore) > /dev/null 2>&1 &\n' > ~/.X.d/volume

# ---------------------------------------------------------------- flat look
# The extension qvwm-flat brings a patched qvwm with a flat light and a flat
# dark theme. If it is installed, use them; "tc-theme light|dark|classic|toggle"
# switches, also from Start > Settings > Appearance. "classic" is qvwm's own
# look, from the default theme written above. The choice is kept in ~/.tc-theme.
FLAT=no
THEME=default
if [ -f /usr/local/share/qvwm/flat-light.qvwm-theme ]; then
  FLAT=yes
  THEME=current
  for t in light dark; do
    { cat /usr/local/share/qvwm/flat-$t.qvwm-theme
      printf 'DefaultIcon\t\t= "tclogo16.xpm"\n'
      printf 'DefaultLargeIcon\t= "app32.xpm"\n'
      printf 'DefaultShortcutIcon\t= "app32.xpm"\n'
      printf 'DefaultMenuItemIcon\t= "blank16.xpm"\n'
    } > "$HOME/.qvwm/flat-$t.qvwm-theme"
  done
  # Menu entries without an icon of their own get an empty one.
  {
    echo '/* XPM */'
    echo 'static char *blank16[] = {'
    echo '"16 16 1 1",'
    echo '". c None",'
    i=0
    while [ $i -lt 15 ]; do echo '"................",'; i=$((i + 1)); done
    echo '"................"};'
  } > "$IMG/blank16.xpm"
  T=$(cat ~/.tc-theme 2> /dev/null || true)
  case "$T" in light|dark|classic) ;; *) T=light ;; esac
  echo $T > ~/.tc-theme
  if [ $T = classic ]; then
    cp "$HOME/.qvwm/default.qvwm-theme" "$HOME/.qvwm/current.qvwm-theme"
  else
    cp "$HOME/.qvwm/flat-$T.qvwm-theme" "$HOME/.qvwm/current.qvwm-theme"
  fi
  cat > ~/.local/bin/tc-theme << 'THEME_END'
#!/bin/sh
# tc-theme light | dark | classic | toggle | background
D=$HOME/.qvwm
CUR=$(cat "$HOME/.tc-theme" 2> /dev/null || echo light)

# Paints the desktop for the current mode: the Tiny Core background for
# light and classic, the dark theme's desktop colour for dark.
background() {
  if [ "$CUR" = dark ] && which hsetroot > /dev/null 2>&1; then
    C=$(sed -n 's/^DesktopColor[^"]*"\(#[0-9A-Fa-f]*\)".*/\1/p' "$D/flat-dark.qvwm-theme" | head -n 1)
    hsetroot -solid "${C:-#0b3a66}"
  elif [ -x "$HOME/.setbackground" ]; then
    "$HOME/.setbackground"
  fi
}

case "$1" in
  light|dark|classic) NEW=$1 ;;
  # toggle changes between light and dark; from classic it goes to dark.
  toggle) if [ "$CUR" = dark ]; then NEW=light; else NEW=dark; fi ;;
  background) background; exit 0 ;;
  *) echo "usage: tc-theme light|dark|classic|toggle|background"; exit 1 ;;
esac
# classic is qvwm's own look: the default theme, without the flat settings.
if [ $NEW = classic ]; then F=$D/default.qvwm-theme; else F=$D/flat-$NEW.qvwm-theme; fi
if [ ! -f "$F" ]; then
  echo "No theme $F. Run qvwm-setup.sh with the extension qvwm-flat loaded."
  exit 1
fi
cp "$F" "$D/current.qvwm-theme"
echo $NEW > "$HOME/.tc-theme"
# qvwm reads its settings again on this signal; open windows stay open.
pkill -HUP -x qvwm
# qvwm paints the desktop in one colour when it starts; paint the background
# for the new mode over it a moment later.
CUR=$NEW
(sleep 4; background) > /dev/null 2>&1 &
THEME_END
  chmod 755 ~/.local/bin/tc-theme
  # At login the background follows the mode as well.
  printf '(sleep 4; "$HOME/.local/bin/tc-theme" background) > /dev/null 2>&1 &\n' > ~/.X.d/background
fi

# The file manager xfe places its own window; start it clear of the shortcuts.
if [ ! -f ~/.config/xfe/xferc ]; then
  mkdir -p ~/.config/xfe
  printf '[OPTIONS]\nxpos=110\nypos=30\n\n[SETTINGS]\nsave_win_pos=1\n' > ~/.config/xfe/xferc
fi

awk '{gsub(/\\t/, "\t"); print}' > /tmp/qv-startmenu.txt << 'M'
[StartMenu]
"\&Programs"\t\t"folder32.xpm"
+
\t"\&Files"\t\t"folder16.xpm"\t"xfe"
\t"\&Web browser"\t\t"globe16.xpm"\t"firefox"
\t"\&Terminal"\t\t"term16.xpm"\t"aterm"
\t"\&Editor"\t\t"page16.xpm"\t"editor"
\t"\&Install software"\t"box16.xpm"\t"apps"
-
"\&Settings"\t\t"gear32.xpm"
+
\t"\&Control Panel"\t"gear16.xpm"\t"cpanel"
\t"\&Volume"\t\t"gear16.xpm"
\t+
\t\t"\&Louder"\t""\t"tc-volume up"
\t\t"\&Quieter"\t""\t"tc-volume down"
\t\t"\&Mute on/off"\t""\t"tc-volume mute"
\t\t"Mi\&xer"\t""\t"tc-volume mixer"
\t-
\t"\&Appearance"\t"gear16.xpm"
\t+
\t\t"\&Light"\t""\t"tc-theme light"
\t\t"\&Dark"\t\t""\t"tc-theme dark"
\t\t"\&Classic"\t""\t"tc-theme classic"
\t-
\t"\&Taskbar"\t\t"app16.xpm"
\t+
\t\t"\&Bottom"\t""\tQVWM_BOTTOM
\t\t"\&Top"\t\t""\tQVWM_TOP
\t\t"\&Left"\t""\tQVWM_LEFT
\t\t"\&Right"\t""\tQVWM_RIGHT
\t-
-
"\&Run"\t\t\t"run32.xpm"\t"flrun"
""\t\t\t""\t\tQVWM_SEPARATOR
"Sh\&ut down"\t\t"power32.xpm"\t"exittc"
"E\&xit to prompt"\t"term32.xpm"\tQVWM_EXIT

M

# The Appearance menu only makes sense with the flat themes.
if [ $FLAT = no ]; then
  awk '/Appearance/ { n = 6 } n > 0 { n--; next } { print }' /tmp/qv-startmenu.txt > /tmp/qv-startmenu.tmp
  mv /tmp/qv-startmenu.tmp /tmp/qv-startmenu.txt
fi

awk '{gsub(/\\t/, "\t"); print}' > /tmp/qv-desktopmenu.txt << 'M'
[DesktopMenu]
"\&Refresh"\t\t""\t\t"xrefresh"
"Re\&start qvwm"\t""\t\tQVWM_RESTART
""\t\t\t""\t\tQVWM_SEPARATOR
"\&Terminal"\t\t"term16.xpm"\t"aterm"
"\&Files"\t\t"folder16.xpm"\t"xfe"
""\t\t\t""\t\tQVWM_SEPARATOR
"L\&ineup Icon"\t\t""\t\tQVWM_LINEUP_ICON
"Taskbar"\t\t""\t\tQVWM_TOGGLE_TASKBAR
""\t\t\t""\t\tQVWM_SEPARATOR
"\&Exit qvwm"\t\t""\t\tQVWM_EXIT

M

awk '{gsub(/\\t/, "\t"); print}' > /tmp/qv-shortcuts.txt << 'M'
[Shortcuts]
"Files"\t\t\t"folder32.xpm"\t"xfe"
"Web browser"\t\t"globe32.xpm"\t"firefox"
"Terminal"\t\t"term32.xpm"\t"aterm"

M

# Windows that ask for the top-left corner would cover the shortcuts.
awk '{gsub(/\\t/, "\t"); print}' > /tmp/qv-apps.txt << 'M'
[Applications]
"Xfe"\t\tSMALL_PIX="folder16.xpm", LARGE_PIX="folder32.xpm", GEOMETRY="+110+30"
"aterm"\t\tSMALL_PIX="term16.xpm", LARGE_PIX="term32.xpm", GEOMETRY="+150+70"
"XTerm"\t\tSMALL_PIX="term16.xpm", LARGE_PIX="term32.xpm"
"firefox"\tSMALL_PIX="globe16.xpm", LARGE_PIX="globe32.xpm"
"Nightly"\tSMALL_PIX="globe16.xpm", LARGE_PIX="globe32.xpm"
"desktop_icon"\tSTICKY, NO_FOCUS, NO_TBUTTON
"panel"\t\tSTICKY, NO_FOCUS, NO_TBUTTON

M

printf '[Indicators]\n\n' > /tmp/qv-indicators.txt

awk '
function put(f,   l) { while ((getline l < f) > 0) print l; close(f) }
/^\[StartMenu\]/    { put("/tmp/qv-startmenu.txt");   skip = 1; next }
/^\[DesktopMenu\]/  { put("/tmp/qv-desktopmenu.txt"); skip = 1; next }
/^\[Shortcuts\]/    { put("/tmp/qv-shortcuts.txt");   skip = 1; next }
/^\[Applications\]/ { put("/tmp/qv-apps.txt");        skip = 1; next }
/^\[Indicators\]/   { put("/tmp/qv-indicators.txt");  skip = 1; next }
# The Windows key opens the start menu, like Ctrl+Esc.
/^\[ShortCutKeys\]/ { skip = 0; print
  print "Super_L\t\tNone\t\tQVWM_POPUP_START_MENU"
  print "Super_R\t\tNone\t\tQVWM_POPUP_START_MENU"; next }
/^\[/ { skip = 0 }
skip { next }
/^ImagePath[ \t]/   { print "ImagePath\t\t= \"" img "\""; next }
/^ClockFormat[ \t]/ { print "ClockFormat\t\t= \"%H:%M\""; next }
/^UsePager[ \t]/    { print "UsePager\t\t= False"; next }
/^PagingSize[ \t]/  { print "PagingSize\t\t= 1x1"; next }
/^TopLeftPage[ \t]/ { print "TopLeftPage\t\t= +0+0"; next }
/^include.*debian.qvwm-theme/ { print "include\t\t\t" home "/.qvwm/" theme ".qvwm-theme"; next }
{ print }
' img="$IMG" home="$HOME" theme="$THEME" $SRC > ~/.qvwmrc
rm -f /tmp/qv-*.txt
echo "Written: ~/.qvwmrc and $(ls "$IMG" | wc -l) icons in $IMG"
