#!/usr/bin/env python3
"""Makes audio/voices/: people talk nonsense in which only the money words are clear, machines read their real lines.
  people:   <id>_0 .. <id>_5.ogg   (0-1 short, 2-4 normal, 5 question), read by Piper (voice en_US libritts_r, CC BY 4.0)
  machines: line_<md5 of the text, 8 letters>.ogg for every line in the game, <id>_0 .. 2 for a line nobody prepared (espeak-ng)
Run again after a machine got a new line:  PIPER_MODEL=/path/en_US-libritts_r-medium.onnx python3 tools/gen_voices.py [machines|people|ID ...]
Needs: numpy, piper-tts (pip, people only), espeak-ng (machines only, ESPEAK="command" if it is elsewhere), ffmpeg."""
import glob, hashlib, io, json, os, random, re, shlex, subprocess, sys, wave
import numpy as np
from gen_sfx import SR, TAU, crush, fade, filt, limit, loud

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "audio", "voices")
LEVEL = -20

# id: (espeak voice, pitch 0-99, words a minute, treatment)
MACHINES = dict(accounts=("en-us", 4, 170, "vault"), unit7=("en-gb", 72, 180, "tin"), captcha=("en-us+f3", 48, 180, "tin"), auditor=("en-gb-x-rp", 0, 160, "deep"),
                snax=("en-us+f2", 92, 200, "toy"), npc=("en-us", 50, 175, "toy"), vend=("en-us+m3", 25, 170, "wobble"))
SPARE = ["Processing.", "Your call is important to nobody.", "Please hold. Holding is billable."]

# id: (Piper speaker, pitch, slowness, six phrases). Everybody else is made up from CHAT by their name.
PEOPLE = dict(
    handler=(378, .92, 1.1, ["Mmm, dahling.", "Oh, blessem.", "Hooba looba, ten percent, dahling.", "Oh, sweeda poom. Vashna moola, INVOICE.", "Nah nah nah, dahling. Shooba dee commission.", "Mmm? Wabba doo, dahling?"]),
    you=(612, .94, 1.0, ["Yah, yah.", "Blarf.", "Gruzza numma, my bridge.", "Hebba gonna blassa, pay me.", "Murfa durf. Every flippin time.", "Wassa? Unpaid?"]),
    escrow=(27, .9, 1.2, ["Hrrumph.", "Peasant.", "Hrrm, blustrous vorn, the rent.", "Pompadoo grandivorse. Oxygen, EXTRA.", "I say, wuffleton. Deposit forfeited.", "Hrrm? Vorble, tenant?"]),
    overhead=(117, 1.0, .85, ["Hup hup!", "Synergy!", "Brakka brakka, quarterly TARGETS!", "Hup! Stratta gorra, consultants, FORWARD!", "Leverajja the bludda, going forward!", "Wotta budget?"]),
    quota=(90, .86, .95, ["Gah!", "Faster!", "Grubba shubba, no lunch break!", "Dig, ya gromma lubbas! QUOTA!", "Hoy! Brogga drabba, unpaid overtime!", "Hah? Brogga TIRED?"]),
    depreciator=(36, .76, 1.25, ["Worthless.", "Mmmoooold.", "Gloom, gloovah, minus ten percent.", "Allah thingsa rustle. Written off.", "Ohhh, wunce it wassa shiny. Wunce.", "Whassa it WORTH?"]),
    salvage=(738, .92, 1.05, ["Heh heh.", "Aye, junk.", "Haggis baggis, slightly used.", "Aye, rubba scrubba, one careful owner.", "Heh, clonka bonka. No refunds.", "Eh? Wassa bent?"]),
    mags=(657, .9, 1.0, ["Tch.", "Overdue.", "Yabba dokka, parking FEE.", "Tch, morra lubba, dockin charges.", "Uh huh, uh huh. Cash.", "Yabba got money?"]),
    variance=(315, 1.0, 1.15, ["Ooh, sweetie.", "Double.", "Ooh la, wooza bettin, sweetie.", "Rolla lolla, the house wins.", "Mwah, mwah. Losa it all.", "Ooh? Double or nuffin?"]),
    olm=(783, 1.12, 1.15, ["Next.", "Um, form.", "Ahem, fiddla paddla, form nine B.", "Ummm, stampa lampa, in triplicate.", "Nnnope. Queue of the other quimble.", "Ahem? Habba permit?"]),
    discount=(135, .95, 1.2, ["Ommmm.", "Bless.", "Ommma nomma, fifty percent.", "Sanctus bargainus, while stocks last.", "Glorra to the coupon, amen.", "Ommm? Hassa coupon?"]),
    halfcent=(45, 1.3, .85, ["Heya!", "Cheers!", "Heya heya, glugga lugga, one credit!", "Bibba dibba, put it on the tab!", "Slurpa durpa, tips welcome!", "Heya, nudda one?"]),
    skipper=(414, .96, 1.1, ["Three days.", "Oh boy.", "Lorda murda, three days to pension.", "Steddy, steddy, mah boata.", "Wurra gonna be fine. Totally insured.", "Didja hear dat?"]),
    founder=(342, .84, 1.2, ["Mine.", "Ha. Invoice.", "I inventa da INVOICE.", "Ollathis wassa fields. Taxable fields.", "Hoo, yunga blubba, payable now.", "Whoda signed dis?"]),
    chip=(279, 1.2, .9, ["Bruh.", "Pfft.", "Bruh, dadda bought me two.", "Yolla yolla, papa's credit card.", "Pfft, totes shibba. Losah.", "Bruh, poora much?"]),
    vivian=(693, .97, 1.0, ["Darling.", "Cheaper.", "Oh, please, minna margin.", "Shivva davva, I undercut you.", "Tsk tsk. Lowest bidda.", "Is thatta your best offa?"]),
    gus=(801, 1.1, .95, ["Ayyy!", "Burp.", "Ayyy, brudda in law, lenda money.", "Bogga hogga, pay you tuesday.", "Uhh, sista says hi.", "Ayy, gotta twenty?"]),
    inspector=(297, .95, 1.0, ["Fine.", "Aha!", "Aha, contrabubba. FINE.", "Openna da trunka. Slowly.", "Nudda one. Double fine.", "Annything to declarra?"]),
    pirate=(648, .88, 1.0, ["Yarrr.", "Refund!", "Yarrr, collecta da loyalty points.", "Arrr, plunda wunda, tenth one free.", "Handa ova da booty. Get receipt.", "Yarr, memba card?"]),
    widow=(576, .92, 1.25, ["Condolences.", "Sob.", "Ohh, boo hoo hoo, coffin SALE.", "Poora luvva. Two for one.", "Sniffa sniffa, sign here, dear.", "Measura shoulders?"]),
    gran=(702, 1.12, 1.2, ["Hee hee.", "Biscuit?", "Eee, dearie, holda my knitting.", "Backa in my day, we shotta them twice.", "Hee hee hee. Bang bang, dearie.", "Hungry, dearie?"]),
    joy=(54, 1.15, .85, ["Yay!", "Smile!", "Yippa yippa, wellness is mandatory!", "Breeva in, breeva out, sign here!", "Happa happa, or else!", "Areya HAPPY yet?"]),
    lawyer=(756, 1.0, .8, ["Objection.", "Allegedly.", "Hereby wherefore wibba, billable.", "Notwithstanda blanda, sue sue sue.", "Without prejudissa, my hourly rate.", "Allegedly whom?"]),
    doc=(270, 1.1, 1.0, ["Hmm.", "Oops.", "Hmm, probabubbly safe.", "Ach, sciensa schmiensa, stand back.", "Oopsa. Nobody touch the flooble.", "Doesit hurt? Probably?"]),
    sister=(675, .86, 1.2, ["Bless.", "Donate.", "Blessa messa, cash or card.", "Sinna winna, suggested donation.", "Hallelooya, plus tax.", "Confessa debts?"]),
    overbid=None,
    parrot=(54, 1.7, 1.1, ["Squawk!", "Liar!", "Rawk! Pretty invoice!", "Squawk! He did it! He did it!", "Rawk! Call my lawyer!", "Rawk! Cracka?"]),
    goose=(27, 1.6, 1.0, ["Honk.", "Honk honk.", "Honk. Honk honk. BREAD.", "Honka honka, honk honk honk.", "Hhhhhonk.", "Honk?"]))
del PEOPLE["overbid"]
WOMEN = "odette darn cook print escalation mum trucker".split()
SILENT = ["ficus", "mime"]
SPARES = ["any0", "any1", "any2", "any3"]         # bosses and whoever is not in data/characters
CHAT = "blarfa dooby wabba snoodle grumma fizzle hooba plonka mervin dibba shabba wuffle brogga lumpa tooda nerfa gibbla vanna moopa crumbla zubba finkle".split()
MONEY = ["invoice", "deposit", "refund", "no refunds", "plus tax", "overdue", "receipt", "insurance", "discount", "cash only", "late fee", "expenses"]
LOW, HIGH = [135, 720, 846, 531, 522, 666, 288, 855, 882, 495, 360, 459, 432, 261, 477, 729, 504, 405, 369, 189, 549, 333, 747, 441, 774, 387], [585, 558, 9, 603, 162, 396, 513, 207, 351]


def made_up(who):
    r = random.Random(who)
    w = lambda n: " ".join(r.sample(CHAT, n))
    m = r.sample(MONEY, 5)
    say = [w(1) + ".", m[0] + ".", w(2) + ", " + m[1] + ".", w(3) + ". " + m[2].upper() + ".", w(1) + " " + w(1) + ", " + w(2) + ", " + m[3] + ".", w(2) + ", " + m[4] + "?"]
    return r.choice(HIGH if who in WOMEN else LOW), r.uniform(.9, 1.15), r.uniform(.9, 1.15), [s[0].upper() + s[1:] for s in say]


def characters():
    return [c["id"] for f in sorted(glob.glob(ROOT + "/data/characters/*.json")) for c in json.load(open(f))]


def machine_lines():
    """{text: who} for everything a machine says through Sfx.talk"""
    out = {}
    def walk(o, who, nested):
        if isinstance(o, list): return [walk(v, who, nested) for v in o]
        if not isinstance(o, dict): return
        mine = o.get("who", who)
        for k in ("say", "text", "says"):
            if k == "text" and not ("who" in o or nested) or k == "text" and "say" in o: continue
            for t in o[k] if isinstance(o.get(k), list) else [o.get(k)]:
                if isinstance(t, str) and mine in MACHINES: out[t] = mine
        for k, v in o.items(): walk(v, mine, nested or k == "choices")
    for d in "tales missions bosses encounters".split():
        for f in sorted(glob.glob("%s/data/%s/*.json" % (ROOT, d))): walk(json.load(open(f)), "", False)
    one = "|".join(MACHINES)
    for f in sorted(glob.glob(ROOT + "/core/*.gd") + glob.glob(ROOT + "/play/*.gd")):
        code = open(f).read()
        for who, t in re.findall(r'\["(%s)", "([^"%%]+)"\]' % one, code): out[t] = who
        for t, who in re.findall(r'say\("([^"%%]+)", "(%s)"' % one, code): out[t] = who
    return out


def up(x, sr, speed=1.0):
    n = int(len(x) * SR / sr / speed)
    return np.interp(np.arange(n) * sr * speed / SR, np.arange(len(x)), x)


def trim(x):
    on = np.flatnonzero(np.abs(x) > .02 * np.abs(x).max())
    return x[max(0, on[0] - 400):on[-1] + 1500]


def save(name, x, hi):
    x = filt(x / np.abs(x).max(), 240, hi)
    x = fade(np.tanh(1.5 * x / np.abs(x).max()), .003, .03)[None]
    for _ in range(4): x = limit(x * 10 ** ((LEVEL - loud(x)) / 20))
    pcm = (np.clip(x[0], -1, 1) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", "-ar", "22050", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                    "-c:a", "libvorbis", "-q:a", "3", os.path.join(OUT, name + ".ogg")], input=pcm, check=True)
    return x.shape[1] / SR


def machine(who, text, room=99.0):
    voice, pitch, wpm, how = MACHINES[who]
    while True:
        b = subprocess.run(shlex.split(os.environ.get("ESPEAK", "espeak-ng")) + ["-v", voice, "-p", str(pitch), "-s", str(wpm), "--stdout", text.lower().replace("snax hq", "snacks H Q")], capture_output=True, check=True).stdout
        i = b.index(b"data") + 8
        x = trim(up(np.frombuffer(b[i:len(b) - (len(b) - i) % 2], "<i2") / 32768.0, int.from_bytes(b[24:28], "little")))
        if len(x) / SR < room or wpm > 330: break
        wpm = int(wpm * 1.1)
    t = np.arange(len(x)) / SR
    x = x / np.abs(x).max()
    if how == "vault": x = x * (1 + .5 * np.sign(np.sin(TAU * 55 * t))) + .5 * np.pad(x, (1300, 0))[:len(x)]
    if how == "deep": x = x + .6 * np.pad(x, (700, 0))[:len(x)] * np.sin(TAU * 38 * t)
    if how == "toy": x = crush(x, 4, 5)
    if how == "tin": x = x * (1 + .35 * np.sin(TAU * 90 * t)) + .4 * np.pad(x, (220, 0))[:len(x)]
    if how == "wobble": x = np.interp(np.arange(len(x)) + 160 * np.sin(TAU * 3.1 * t), np.arange(len(x)), x)
    return trim(x)


def main():
    os.makedirs(OUT, exist_ok=True)
    want = sys.argv[1:] or ["machines", "people"]
    if "machines" in want:
        lines = machine_lines()
        keep = {"line_" + hashlib.md5(t.encode()).hexdigest()[:8] for t in lines}
        for f in glob.glob(OUT + "/line_*.ogg"):                # lines that are no longer in the game
            if os.path.basename(f)[:-4] not in keep: [os.remove(g) for g in (f, f + ".import") if os.path.exists(g)]
        late = 0
        for t, who in lines.items():
            room = len(t) / 22.0 + 2.6                          # how long play/hud_radio.gd shows it
            d = save("line_" + hashlib.md5(t.encode()).hexdigest()[:8], machine(who, t, room), 4200)
            late += d > room + .1
        for who in MACHINES:
            for i, t in enumerate(SPARE): save("%s_%d" % (who, i), machine(who, t), 4200)
        print("machines: %d lines, %d too long for the radio" % (len(lines), late))
    ids = [c for c in characters() + SPARES if c not in MACHINES and c not in SILENT]
    ids = ids if "people" in want else [c for c in ids if c in want]
    if ids:
        from piper import PiperVoice, SynthesisConfig
        v = PiperVoice.load(os.environ["PIPER_MODEL"])
        for who in ids:
            spk, pitch, slow, say = PEOPLE.get(who) or made_up(who)
            ds = []
            for i, t in enumerate(say):
                x = np.concatenate([c.audio_float_array for c in v.synthesize(t, SynthesisConfig(speaker_id=spk, length_scale=slow * pitch, noise_scale=.8, noise_w_scale=.9))])
                ds.append(save("%s_%d" % (who, i), trim(up(x, v.config.sample_rate, pitch)), 5200))
            print("%-12s" % who, " ".join("%.1f" % d for d in ds), flush=True)


if __name__ == "__main__": main()
