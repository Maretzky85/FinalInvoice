#!/usr/bin/env python3
"""Makes audio/voices/ for the three styles of OPTIONS > VOICE STYLE (Sfx.voice_for picks):
  calm:   <id>_0 .. _5      nonsense in which only the money words are clear (0-1 short, 2-4 normal, 5 question), read by Piper (en_US libritts_r, CC BY 4.0)
  wild:   <id>_w0 .. _w9    the same people overacting (0-2 short, 3-7 normal, 8-9 question): Piper, then pitch, throat and timing bent with WORLD
  robots: line_<md5 of the text, 8 letters>   everybody's real lines by espeak-ng. Machines read theirs in every style; <id>_0 .. _2 for a machine line nobody prepared
After a changed line:  tools/gen_voices.py lines      Everything: PIPER_MODEL=/path/en_US-libritts_r-medium.onnx python3 tools/gen_voices.py [lines|calm|wild|ID ...]
Needs numpy, ffmpeg, espeak-ng (lines; ESPEAK="command" if it is elsewhere), piper-tts and pyworld (people)."""
import multiprocessing as mp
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
# the actor: id: (how far the pitch swings, throat size <1 = giant >1 = tiny, wobble, growl, stretch of the ending)
ACT = dict(handler=(2.2, .94, .03, .1, 1.9), you=(1.6, .95, 0, .25, 1.3), escrow=(2.4, .84, .02, .25, 1.8), overhead=(1.9, .92, 0, .5, 1.1), quota=(1.7, .8, 0, .8, 1.3), depreciator=(1.8, .72, .07, .5, 2.2),
           salvage=(2.2, .88, .02, .5, 1.6), mags=(1.8, .9, 0, .3, 1.5), variance=(2.6, 1.02, .04, 0, 2.1), olm=(1.7, 1.2, .04, 0, 1.8), discount=(.5, .9, .05, 0, 2.3), halfcent=(2.4, 1.3, 0, 0, 1.2),
           skipper=(2.0, .95, .06, .1, 1.7), founder=(1.8, .8, .08, .4, 1.8), chip=(2.4, 1.15, 0, 0, 1.6), vivian=(2.2, 1.0, 0, 0, 1.8), gus=(2.2, .95, 0, .4, 1.8), inspector=(1.8, 1.02, 0, 0, 1.6),
           pirate=(2.2, .82, .03, .8, 1.9), widow=(2.6, 1.0, .1, 0, 2.2), gran=(2.4, 1.15, .11, .15, 1.6), joy=(2.9, 1.2, 0, 0, 1.4), lawyer=(1.8, 1.08, 0, 0, 1.1), doc=(2.8, 1.12, .04, 0, 1.4),
           sister=(1.8, .95, .06, 0, 2.1), parrot=(2.8, 1.45, .06, .5, 1.3), goose=(2.0, 1.35, 0, .9, 1.4))
# four more lines each for the wild ones: short, normal, normal, question
MORE = dict(
    handler=["Tsk, dahling.", "Oh no no no, blooma dooma. TEN percent.", "Mwah! Lovva the explosions, dahling.", "Dahling, you alive?"], you=["Oh, grumph.", "Bang bang, bill bill. Expenses.", "Nobba dies for free, pal.", "Who pays dis?"],
    escrow=["Ghastly.", "Poppa cockle, breathing costs EXTRA.", "Hoity toity, evict the blighta.", "Hrrm, you BREATHE here?"], overhead=["Kay pee eye!", "Alla units, circla back! OVERTIME!", "Gorra align the stakka holdas!", "Whoza deliverable?"],
    quota=["Dig!", "Grahh! Shovva da rocks, no refunds!", "Mah granny digga faster!", "Whadda BREAK?"], depreciator=["Duuust.", "All thinga crumbla. Even invoices.", "Usedta be worth more, you.", "Rusty, izzit?"],
    salvage=["Och!", "Wee dent, wee dent. Full PRICE.", "Scrappa doodle, fell offa moon.", "Ye wanna buy a wing?"], mags=["Pfff.", "Parka wonky, pay twice.", "Lubba dubba, late FEE.", "Whatcha want now?"],
    variance=["Jackpot!", "Oooh, betta betta, lose lose.", "Kissa kissa, thank you for the money.", "Feela lucky, sweetie?"], olm=["Denied.", "Um, umma, the stampa is on holiday.", "Fillout form, to getta the form.", "Didja queue?"],
    discount=["Amen.", "Ommma, buy one, regretta one.", "Holy moly, clearance SALE.", "Wanna be saved, ten percent?"], halfcent=["Oopsie!", "Shaka shaka, shaken notta paid!", "Wheee, happa hour is over!", "Fizzy or dizzy?"],
    skipper=["Mah pension!", "Nooo no no, notta the paint!", "Almosta home, almosta home.", "Izzat a missile?"], founder=["Bah!", "I billa the dinosaurs. Overdue.", "In mah day, war wassa cash only.", "Whereza my cut?"],
    chip=["Yeet!", "Bruh, daddy's lawya's lawya.", "Lol nubba, buy betta guns.", "You even funded?"], vivian=["Tsk.", "Half price, twica the blast.", "Shoppa around, darling, I dare you.", "They paida you WHAT?"],
    gus=["Bruuudda!", "Lossa the ship. Again. Lossa yours.", "Mama said you gotta share the money.", "You usin dat gun?"], inspector=["Papers!", "Tutta tut, undeclared sandwich. FINE.", "Rubba glovva time.", "And whatsa DIS?"],
    pirate=["Arrr!", "Walka da plank, then ratta us five stars.", "Shivva me refunds!", "Yarr, any coupons?"], widow=["Boo hoo.", "Whaaa, he neva paid the coffin.", "Such a lovva corpse. Deposit.", "Willya be next, dear?"],
    gran=["Yoo hoo!", "Eeeh, I gotta grenade in mah purse.", "Sitta straight, shoota straight.", "Whoza rude boy?"], joy=["Wheee!", "Mandatory hug, mandatory hug!", "Sadness issa late fee!", "Whya notta smiling?"],
    lawyer=["Sue!", "Pursuant to blabba, you owe me.", "I bill for this breath. And this.", "Canna you prove it?"], doc=["Eureka!", "Bubbla bubbla, boom. Oh dear.", "Itsa safe-ish. Safe-ish!", "Whicha button did you press?"],
    sister=["Repent.", "Blessa the wallet, open the wallet.", "Heavena takes all major cards.", "Forgotta somethin, child?"], parrot=["Rawk!", "Squawk! Pay the bird! Pay the bird!", "Rawk! He hassa no money!", "Squawk! Whoza ugly?"],
    goose=["HONK!", "Honk honk, honk. HOOONK.", "Hooonk. Honka honk, BREAD NOW.", "Honk honk honk?"])
READER = dict(escrow=("en-gb-x-rp", 20), salvage=("en-gb-scotland", 30), pirate=("en-gb-scotland+croak", 15), depreciator=("en-us+croak", 0), overhead=("en-us+m7", 40), quota=("en-us+m5", 5), handler=("en-us+f4", 30), you=("en-us+m1", 35),
              gran=("en-gb+f5", 75), goose=("en-us+croak", 80), parrot=("en-us+croak", 99), joy=("en-us+f2", 85), chip=("en-us+m4", 70), boss=("en-us+m5", 10))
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


def spoken_lines():
    """{text: who} for everything anybody says through Sfx.talk; the same words said twice: a machine wins"""
    out = {}
    def add(t, who):
        if isinstance(t, str) and t and "%" not in t and who not in SILENT and not (out.get(t) in MACHINES): out[t] = who
    def walk(o, who, nested):
        if isinstance(o, list): return [walk(v, who, nested) for v in o]
        if not isinstance(o, dict): return
        mine = o.get("who", who)
        for k in ("say", "text", "says"):
            if k == "text" and ("say" in o or not ("who" in o or nested)): continue
            for t in o[k] if isinstance(o.get(k), list) else [o.get(k)]: add(t, mine)
        for k, v in o.items(): walk(v, mine, nested or k == "choices")
    for d, who in dict(tales="", missions="handler", bosses="boss", encounters="").items():
        for f in sorted(glob.glob("%s/data/%s/*.json" % (ROOT, d))): walk(json.load(open(f)), who, False)
    out.pop("", None)
    ids = "|".join(characters())
    for f in sorted(glob.glob(ROOT + "/core/*.gd") + glob.glob(ROOT + "/play/*.gd")):
        code = open(f).read()
        for who, t in re.findall(r'\["(%s)", "([^"]+)"\]' % ids, code): add(t, who)
        for t, who in re.findall(r'\bsay\("([^"]+)", "(%s)"' % ids, code): add(t, who)
        for t in re.findall(r'\bsay\("([^"]+)"\)', code): add(t, "handler")
    return {t: w or "accounts" for t, w in out.items() if w}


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
    if who in MACHINES: voice, pitch, wpm, how = MACHINES[who]
    else:
        r = random.Random(who + "!")
        voice, pitch = READER.get(who) or ("en-us+" + r.choice(["f1", "f2", "f3", "f4", "f5"] if who in WOMEN + ["mags", "variance", "vivian", "widow", "sister", "escalation"] else ["m1", "m2", "m3", "m4", "m6", "m7"]), r.randint(5, 90))
        wpm, how = 175, "tin"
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


def act(x, sr, how, question, r):
    """overacting: WORLD takes the voice apart into pitch, throat and breath, each is bent, then it is put together again"""
    import pyworld as pw
    swing, throat, wobble, growl, stretch = how
    x = x.astype(np.float64)
    f0, t = pw.harvest(x, sr, f0_floor=60, f0_ceil=600)
    sp, ap = pw.cheaptrick(x, f0, t, sr), pw.d4c(x, f0, t, sr)
    n, on = len(f0), f0 > 0
    if on.sum() < 8: return x
    mid = np.exp(np.log(f0[on]).mean())
    u = np.linspace(0, 1, n)
    line = r.choice([.16 * np.sin(TAU * (u * 1.5 + .1)), .22 * (.5 - u), .25 * np.sin(np.pi * u) - .1, .13 * np.sin(TAU * 2.2 * u)])      # the melody of the whole line
    if question: line = -.12 + .5 * np.clip((u - .55) / .45, 0, 1) ** 1.5
    lf = np.where(on, np.log(np.maximum(f0, 1) / mid), 0) * swing + line * min(1.4, swing / 1.6)
    lf += wobble * np.sin(TAU * 5.6 * t) * np.clip(u * 2, .3, 1)
    f = np.where(on, np.clip(mid * np.exp(np.clip(lf, -.9, .95)), 55, 900), 0)
    k = np.arange(sp.shape[1])
    src = np.clip(k / throat, 0, k[-1])
    lo = src.astype(int); hi = np.minimum(lo + 1, k[-1]); w = src - lo
    sp, ap = (np.ascontiguousarray(m[:, lo] * (1 - w) + m[:, hi] * w) for m in (sp, ap))
    if growl: ap = np.clip(ap + .25 * growl * (1 - ap), 0, 1)
    pace = np.ones(n)                                                     # quick start, drawn-out end
    last = np.flatnonzero(on)[-1]
    pace[:int(n * .5)] = .88
    pace[max(0, last - int(n * .2)):last + 1] = stretch
    pos = np.interp(np.arange(0, pace.sum()), np.cumsum(pace) - pace[0], np.arange(n))
    a = np.clip(pos.round().astype(int), 0, n - 1)
    f, sp, ap = f[a].copy(), sp[a].copy(), ap[a].copy()
    y = pw.synthesize(f, sp, ap, sr)
    if growl:
        g = np.interp(np.arange(len(y)) / sr, np.arange(len(f)) * .005, np.where(f > 0, f, mid)) / 2
        y = y * (1 - .55 * growl * (.5 + .5 * np.sin(TAU * np.cumsum(g) / sr)))
    return y


def person(job):
    """one character in one style, in a process of its own"""
    who, wild = job
    from piper import PiperVoice, SynthesisConfig
    global piper
    if "piper" not in globals(): piper = PiperVoice.load(os.environ["PIPER_MODEL"])
    spk, pitch, slow, say = PEOPLE.get(who) or made_up(who)
    r = random.Random(who + "?")
    if wild:
        more = MORE.get(who) or [r.choice(CHAT).capitalize() + "!", " ".join(r.sample(CHAT, 4)).capitalize() + ". " + r.choice(MONEY).upper() + "!", " ".join(r.sample(CHAT, 2)).capitalize() + ", " + r.choice(MONEY) + ", " + r.choice(CHAT) + ".", r.choice(MONEY).capitalize() + ", " + r.choice(CHAT) + "?"]
        say = say[:2] + more[:1] + say[2:5] + more[1:3] + [say[5], more[3]]
        how = ACT.get(who) or (r.uniform(1.6, 2.7), r.choice([.8, .88, .95, 1.08, 1.2, 1.3]), r.choice([0, 0, .04, .08]), r.choice([0, 0, .3, .6]), r.uniform(1.2, 2.1))
    ds = []
    for i, t in enumerate(say):
        x = np.concatenate([c.audio_float_array for c in piper.synthesize(t, SynthesisConfig(speaker_id=spk, length_scale=slow * pitch, noise_scale=.9 if wild else .8, noise_w_scale=.9))])
        x = trim(x)
        if wild: x = act(x, piper.config.sample_rate, how, t.endswith("?"), r)
        ds.append(save("%s_%s%d" % (who, "w" if wild else "", i), trim(up(x, piper.config.sample_rate, pitch)), 5200 if not wild else 7000))
    return "%-12s %s %s" % (who, "wild" if wild else "calm", " ".join("%.1f" % d for d in ds))


def name_of(t): return "line_" + hashlib.md5(t.encode()).hexdigest()[:8]
def room_of(t): return len(t) / 22.0 + 2.6                                # how long play/hud_radio.gd shows it


def read(job):
    who, t = job
    return save(name_of(t), machine(who, t, room_of(t)), 4200) > room_of(t) + .1


def two_cores(turn):
    """otherwise every worker starts a thread for every core and they wait for each other"""
    with turn.get_lock(): i, turn.value = turn.value, turn.value + 1
    cores = sorted(os.sched_getaffinity(0))
    os.sched_setaffinity(0, {cores[(2 * i + k) % len(cores)] for k in (0, 1)})


def main():
    os.makedirs(OUT, exist_ok=True)
    want = sys.argv[1:] or ["lines", "calm", "wild"]          # Piper never reads the same way twice: "calm" also replaces takes that Maro liked
    ctx = mp.get_context("spawn")
    with ctx.Pool(6, two_cores, (ctx.Value("i", 0),)) as pool:
        if "lines" in want:
            lines = spoken_lines()
            keep = {name_of(t) for t in lines}
            for f in glob.glob(OUT + "/line_*.ogg"):                      # lines that are no longer in the game
                if os.path.basename(f)[:-4] not in keep: [os.remove(g) for g in (f, f + ".import") if os.path.exists(g)]
            late = sum(pool.map(read, [(w, t) for t, w in lines.items()], 8))
            for who in MACHINES:
                for i, t in enumerate(SPARE): save("%s_%d" % (who, i), machine(who, t), 4200)
            print("lines: %d (%d by machines), %d too long for the radio" % (len(lines), sum(w in MACHINES for w in lines.values()), late))
        ids = [c for c in characters() + SPARES if c not in MACHINES and c not in SILENT]
        one = [c for c in ids if c in want]
        jobs = [(c, w) for w, n in ((False, "calm"), (True, "wild")) for c in (ids if n in want else one)]
        for l in pool.imap(person, jobs): print(l, flush=True)


if __name__ == "__main__": main()
