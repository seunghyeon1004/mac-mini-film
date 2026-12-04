# Turns shotlist.txt into MiniMax H3 ref2va six-section prompts (pNN.txt). Letters in <> name reference pictures.
# Usage: cd shots && python3 ../make_prompts.py
import re
D={'I':("../refs/ida/image.png","the young woman clockmaker in <Picture {n}>, with auburn hair in a single long braid, brass goggles on her forehead, a white linen shirt with rolled sleeves, a dark green waistcoat and a brown leather work apron with small brass tools","her face, auburn braid, brass goggles, white shirt, green waistcoat and leather apron are retained"),
   'B':("../refs/bird/image.png","the small mechanical sparrow in <Picture {n}>, made of polished brass and copper with visible tiny gears and round glass eyes","its brass and copper body, gears and glass eyes are retained"),
   'H':("../refs/heart/image.png","the clockwork chamber inside the clock tower in <Picture {n}>, with enormous brass gears and shafts, dusty beams of light from round windows, and at its centre a brass cradle holding a large blue crystal split by a long crack","the gears, shafts, light and the brass cradle with the large cracked crystal are retained"),
   'W':("../refs/workshop/image.png","the clockmaker's workshop in <Picture {n}>, with a wooden workbench covered in brass gears and tiny tools, copper pipes on the stone walls, a glowing oil lamp and a large round window looking out at the clock tower","the workbench, brass gears, copper pipes, oil lamp and round window are retained"),
   'S':("../refs/street/image.png","the cobblestone street in <Picture {n}>, lined with ornate brass-and-stone shopfronts, red awnings and iron lamp posts, with the giant clock tower at the far end","the cobbles, shopfronts, awnings, lamp posts and the clock tower at the end of the street are retained"),
   'Z':("../refs/frozen/image.png","the cobblestone street at noon in <Picture {n}>, with a small boy in a cap in mid-leap above the cobbles beside his wooden hoop, townspeople in long coats, pigeons in the air, steam puffs and the giant clock tower at the far end","the boy, his hoop, the townspeople, pigeons, steam, shopfronts and clock tower are retained"),
   'G':("../refs/gap/image.png","the narrow vertical gap between two enormous brass gears in <Picture {n}>, with big teeth on both sides and dusty light shining through from behind","the two giant gears, their teeth, the narrow gap and the light are retained"),
   'V':("../refs/window/image.png","the view down through a round brass-framed window in <Picture {n}>, onto a cobblestone street far below with a tiny boy in mid-leap beside his hoop and tiny townspeople","the round brass window frame, the street, the boy, the townspeople and the steam are retained"),
   'L':("../refs/belfry/image.png","the stone and brass belfry in <Picture {n}>, with one enormous bronze bell hanging from heavy beams and open arches onto the sky","the bell, beams, arches and sky are retained"),
   'K':("../refs/cradle/image.png","the large dark blue crystal split by a long crack in its brass cradle in <Picture {n}>, inside a dim clockwork chamber","the cracked crystal, its brass cradle and the dim clockwork chamber are retained"),
   'E':("../refs/empty/image.png","the empty cobblestone street at noon in <Picture {n}>, with closed ornate shopfronts, red awnings, unlit iron lamp posts, a clear plain blue sky and the dark clock tower at the far end","the empty street, shopfronts, awnings, lamp posts, plain sky and the dark clock tower are retained"),
   'A':("../refs/apples/image.png","the noon street in <Picture {n}> where a tipped-over wooden fruit cart lies on the right and a long arc of red apples hangs motionless in the air across the street, frozen like a photograph, under the dark clock tower","the street, the tipped cart and every hanging apple stay exactly where they are"),
   'F':("../refs/frozenv/image.png","the frozen cobblestone street at noon in <Picture {n}>, where grey pigeons hang motionless in mid-air, a boy stands still behind his upright wooden hoop, townspeople in long coats stand frozen mid-stride like statues, red awnings, an airship and the dark clock tower at the far end","the street, the frozen pigeons, the boy and his hoop, the frozen townspeople, the awnings, the airship, the dark clock tower and the light are retained"),
   'R':("../refs/resume/image.png","the busy cobblestone street in <Picture {n}>, with the boy behind his upright wooden hoop, the grey pigeons in the air, the townspeople in long coats, the airship and the clock tower at the far end","the street, the boy, the hoop, the pigeons, the townspeople, the light and the camera position are retained exactly"),
   'C':("../refs/city/image.png","the steampunk city in <Picture {n}>, of brass, copper and pale stone, with a giant central clock tower whose white clock face has a small glowing blue crystal at its centre where the hands meet, small airships and steam plumes on the rooftops","its architecture, the clock tower and its clock face, the airships and the brass and copper colours are retained")}
STYLE="The target video is in a realistic cinematic steampunk fantasy style, rich warm colours, soft natural light, fine film grain."
S=[l.split(" | ") for l in open("../shotlist.txt").read().strip().split("\n") if l and not l.startswith("#")]
for n,refs,summ,desc,snd in S:
    refs=refs.split(",") if refs!="-" else ['C']
    m={k:f"<Subject {i+1}>" for i,k in enumerate(refs)}
    sub=lambda t: re.sub(r'<([A-Z])>',lambda x:m[x.group(1)],t)
    defs="\n".join(f"<Subject {i+1}> is "+D[k][1].format(n=i+1)+"." for i,k in enumerate(refs))
    ret="\n".join(f"<Subject {i+1}> (appears in [Shot 1]): fully_preserved - "+D[k][2]+"." for i,k in enumerate(refs))
    open(f"p{int(n):02d}.txt","w").write(f"""#refs: {' '.join(D[k][0] for k in refs)}
subject_definitions:
{defs}

summary:
[reference generation] The target video shows {sub(summ)}

retention_analysis:
{ret}

detailed_description:
{STYLE}
[Shot 1] {sub(desc)}

overall_soundscape:
{snd}

non_diegetic_music:
No music.
""")
print(len(S),"shots")
