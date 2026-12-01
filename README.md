# Macmonium

Turn your MacBook into a harmonium. The **lid is the bellows** and the **keyboard is the keys**.

Rock the lid gently back and forth to pump air, and play. Just like a real harmonium, the air slowly runs out as you play, so keep pumping. More air gives a louder, brighter sound.

## Playing

1. Open **Macmonium** and press **Start playing** (or Return).
2. Rock the lid gently back and forth to fill the bellows with air.
3. Play the keys while you pump.
4. Press **Stop** (or Esc) when you're done.

The harmonium plays on the bottom letter row: one octave, from Sa to high Sa.

```
Z    X    C    V    B    N    M    ,
Sa   Re   Ga   Ma   Pa   Dha  Ni   Sa
```

Sa is middle C (C4), and the "," key plays high Sa (C5). You can also click the on-screen keys.

The window shows:

- the bellows, opening and closing with your lid
- how much air is left
- the notes you're playing, in sargam (Sa Re Ga…) and as C D E…

## The sound

The sound is made entirely in code; there are no recordings. Like a real harmonium, every note has three reeds:

- a main reed
- a twin reed tuned a hair sharp, for the gentle shimmer
- a softer reed an octave below, for body

The air in the bellows sets how loud and how bright the sound is.

## What it uses on your Mac

- **The lid angle sensor**, which it only reads, and only while playing. It never switches a sensor on or off or changes any setting, so there's nothing to put back afterwards.
- **The speakers**, at whatever volume your Mac is set to. It never changes the volume.
- **The keyboard**, only while the Macmonium window is in front. Keys don't type anywhere else, and nothing is recorded.

It also:

- asks for no permissions
- isn't sandboxed, because macOS's sandbox blocks the lid sensor
- never starts by itself; it only runs when you open it

Pumping needs an Apple silicon MacBook with a lid angle sensor. On other Macs the bellows simply stay full.

Tip: keep the lid well open while you play. Closing it puts the Mac to sleep.

## Build & run

Requires macOS 14+ and the Swift 6 toolchain (Xcode command line tools).

```bash
./build.sh            # build build/Macmonium.app
./build.sh --run      # build and launch from ./build
./build.sh --install  # build, copy to /Applications, and launch
```
