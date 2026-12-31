## Independently keyed sheets. Refits replace the relevant entry in file().
extends "res://binder/reports.gd"

const INDEX := ["The brief","Lines & bottom","Drive & helm","Battery & charge","Weight schedule",
    "Turning trials","Stopping & range","Load transfer","Wave tank","Cabin & log"]
var reference=A1.new("solo")

func file() -> Array:
    return [
        ["brief","contents"],["section","probes"],["pod","steering"],
        ["double" if current=="second_pack" else "single","solar"],
        ["ledger"],["turns"],["stopping"],["bags","ballast"],["waves","wind"],["cabin","log"]]

func sheet(x,key):
    var e:Dictionary=records.electrical
    var b=trial.craft
    match key:
        "brief":
            paper(x,"Guide to Aquarius","A1 / 00")
            elevation(x)
            para(x,418,"Retain the old glassfibre hull above the green stripe. Find room beneath it for a quiet drive and a bed long enough for two people, one of whom may eventually materialise.",W,20,INK,526)
            note(x,"Design passage. Leave Maldon with the morning tide. Stop somewhere the curlews can be heard over the motor. Have breakfast there, however late it is.")
        "contents":
            paper(x,"Register of sheets","A1 / IX")
            for i in INDEX.size():
                var y := 148+33*i
                var over := link(Rect2(x,y,W,32),i)
                box(x,y,W,32,SEA if over else Color("e7ece2") if i%2==0 else CREAM)
                mono(x+10,y+23,"%02d"%(i+1),16,CREAM if over else RED)
                text(x+64,y+24,INDEX[i],18,CREAM if over else INK)
                mono(x+427,y+23,"%02d – %02d"%[2*i+1,2*i+2],15,CREAM if over else SEA,96)
            mono(x,504,"FITTED    /    "+NAMES[current].to_upper(),18,RED)
            text(x,531,"A1 is the conversion. Original keeps its own helm and test runs.",16)
            note(x,"When the machinery changes, pull out the offending sheet. Please do not throw away the old ones. The backs are very good paper.")
        "section":
            paper(x,"The old paint line","H–01")
            var h=b.a1 if b.a1 else reference
            section(x,h)
            table(x,409,[["At reader position" if b.a1 else "Section drawn",NAMES[current] if b.a1 else "A1 solo • proposal"],
                ["Beam at rail datum","2.560 m"],["Still-water draught","%.3f m"%h.draught],
                ["Heel • starboard +","%+.2f°"%(-rad_to_deg(h.rest.z))]])
            note(x,"G marks the centre of gravity projected onto this section. The blue line stays level. Walk forward and look again. The old stripe is a poor witness.")
        "probes":
            paper(x,"Where she touches","H–02")
            footprint(x,b.a1 if b.a1 else reference)
            table(x,409,[["A1 • keel and chines","10 + 20 points"],["Drive","Prop, rudder, skeg"],
                ["Skeg below datum","930 mm"],["Prop below datum","885 mm to blade tip"]])
            note(x,"In the basin the skeg touches first. On a sloping bank the bow can beat it to the mud. We check the settled hull against the bed. A passing wave gets no vote.")
        "pod":
            paper(x,"Fixed electric pod","M–01")
            drivetrain(x)
            table(x,410,[["A1 • rated input","%d W"%e.rated_input_W],["Pod allowance","15.3 kg"],
                ["Propeller • dia × pitch","%.1f × %.1f in"%[e.prop_diameter_in,e.prop_pitch_in]],["Reference shaft speed","%d rpm"%e.rpm]])
            note(x,"The propeller would advance about 12.7 knots in a tailor-made screw thread. Unfortunately I have specified the Blackwater. See trial 04 for what we actually get.")
        "steering":
            paper(x,"Power at the wheel","M–02")
            para(x,177,"Turn the wheel hard over. At a standstill, with the motor off, nothing much happens. Put a little power on and the stream behind the propeller gives the rudder something to work with.",W,19,INK,283)
            table(x,307,[["Helm • centre to lock","%.0f° in 0.44 s"%b.HELM_DEGREES],["Lever travel","62% astern to 100%"],
                ["Maximum astern input","1,860 W"],["Thrust ceiling","940 N • assumed"],
                ["A1 • effective fraction","45% at speed"],["Original • comparison","54% at speed"]])
            note(x,"I tried doubling the battery. It took twice as long to go flat at the same input. The motor remained obstinately a three-kilowatt motor. See the next sheet.")
        "single","double":
            var twin:bool=key=="double"
            paper(x,"Twin battery bank" if twin else "Battery underfoot","E–01/B" if twin else "E–01/A")
            cells(x,twin)
            table(x,407,[["Nominal bank","%.1f V   /   %d Ah"%[e.battery_V,e.battery_Ah*(2 if twin else 1)]],
                ["Stored energy","%.2f kWh"%(b.capacity/1000.)],["A1 • pack mass","97 kg" if twin else "48.5 kg"],
                ["Per pack • out / in","%d A   /   %d A"%[e.max_discharge_A,e.max_charge_A]]])
            note(x,"Allow 28 W for the house even at rest. The ratings above belong to the proposed modules. The log counts watt-hours. It cannot tell you what a hot cell is thinking.")
        "solar":
            paper(x,"Light and shore power","E–02")
            pv(x)
            table(x,407,[["A1 • roof modules","780 × 668 mm each"],["Foredeck pair","440 × 350 mm each"],
                ["Solar • model ceiling","%d W after losses"%roundi((e.roof_Wp+e.bow_Wp)*e.solar_derate)],["Shore supply","1,000 W   /   93% net"]])
            note(x,"No sun, tied up. Subtract the house first, then take 93% of the surplus. About 904 watts gets into the bank. From 20%, that leaves four and a half hours for lunch. One pack.")
        "bags":
            paper(x,"The bird club test","WT–03")
            para(x,171,"Four guests at 95 kg apiece. Three on the stern bench, one to port. Stow 80 kg of cameras aft. Carry just the cameras forward. All readings with the skipper at the wheel.",W,18,INK,262)
            mono(x,292,"STILL WATER        SKEG     TRIM     HEEL",17,RED)
            for i in 4:
                var id:String=["solo","party","party_bags_forward","starboard"][i]
                var h=A1.new(id)
                var y := 329+i*41
                box(x,y-24,W,36,Color("e7ece2"))
                text(x+10,y,NAMES[id],18)
                mono(x+183,y,"%d mm   %+.2f°   %+.2f°"%[roundi(1000*h.draught),rad_to_deg(h.rest.y),-rad_to_deg(h.rest.z)],17,INK,340)
            text(x,510,"Positive trim sinks the stern. Positive heel lowers starboard.",16)
            note(x,"Moving the bags gained us 24 mm. Then somebody saw a little egret. Everyone stood on the same side and the lowest rim came down about 13 cm. The skeg came UP.")
        "ballast":
            paper(x,"Where the weight goes","WT–04")
            grid(x,154,219)
            for i in 3:
                var id:String=["low_500","high_500","aft_500"][i]
                var h=A1.new(id)
                var y := 193+61*i
                mono(x+14,y,NAMES[id],16,CREAM,144)
                box(x+159,y-13,490*h.cg.y,14,SWATCH[i])
                mono(x+159,y+20,"G %+.3f m    /    TRIM %+.2f°"%[h.cg.y,rad_to_deg(h.rest.y)],15,CREAM,360)
            para(x,409,"Each block is 500 kg. Bar length gives the height of G above the old paint line. Raise the block and the boat has less tendency to right herself at small angles. Slide it aft instead and she sits down by the stern.",W,19,INK,526)
            note(x,"If you need to get rid of half a tonne in a hurry, first ask what possessed you to bring it. I have underlined this twice. The second line went through the page.")
        "waves":
            paper(x,"On the towing carriage","TR–05")
            grid(x,154,235)
            mono(x+14,179,"RMS DEGREES    /    PITCH    +    ROLL",15,CREAM)
            var ids := group()
            for i in ids.size():
                var row:Dictionary=records.runs[ids[i]]
                var y := 202+i*60
                mono(x+14,y+19,NAMES[ids[i]],15,SWATCH[i],138)
                for j in 2:
                    var a:float=row.pitch if j==0 else row.roll
                    box(x+155,y+18*j,a*56,11,CREAM if j==0 else SWATCH[i])
                    mono(x+163+a*56,y+18*j+11,"%.2f°"%a,14,CREAM,72)
            para(x,414,"White bars show pitch in a head sea. Colour shows roll with waves on the beam. Each reading measures typical movement about the settled angle, excluding the steady tow trim.",W,17,INK,464)
            selector(x)
            note(x,"High ballast rolled LESS in this particular wave. I ran it again. Changing the weight changes the rhythm of the boat. A small roll here tells us very little about her limits.")
        "wind":
            paper(x,"A wet window","TR–06")
            table(x,179,[["Tow speed","2.00 m/s"],["Water depth","5.00 m"],["Crest spacing","10.0 m"],
                ["Trough to crest","0.36 m"],["Run per direction","5 s settle + 40 s log"]])
            para(x,361,"I take a height at nine places down each side. A crest lifting the port shoulder before the starboard one can roll her as well as lift her nose. The faster the water climbs against the bow, the more spray she throws.",W,18,INK,457)
            para(x,488,"The wind catches the fine drops. Compare the wet panes with the little ribbon forward. That ribbon feels the air moving past the boat.",W,17,INK,535)
            note(x,"The large drops come straight back aboard. The little ones go off on an expedition and then come straight back aboard. Must attend to the seals round the windscreen.")
        "cabin":
            paper(x,"Room for two","GA–01")
            grid(x,154,219)
            for side in [-1,1]:
                var edge := []
                for s in Data.SECTIONS: edge.append(Vector2(x+270+s[6].z*62,263+s[6].x*side*62))
                path(edge,CREAM)
            for rect in [[-1.76,-.90,2.13,.61,"SOFA"],[-1.78,.37,.87,.54,"MAP"],[-.88,.42,1.27,.43,"STOW"],
                [.65,-1.04,1.47,.52,"SEAT"],[1.18,.42,.98,.59,"HELM"],[2.65,-.92,.58,1.84,"03"]]:
                var p:=Vector2(x+270+rect[0]*62,263-(rect[1]+rect[3])*62)
                box(p.x,p.y,rect[2]*62,rect[3]*62,ICE)
                mono(p.x+4,p.y+19,rect[4],14,BLUE,rect[2]*62-6)
            mono(x+16,178,"BOW LEFT    /    STARBOARD ABOVE",14,CREAM)
            mono(x+16,358,"03    THREE SEATS    /    TOOL LOCKER",14,BRASS)
            table(x,409,[["A1 • clear footwell","600 mm"],["A1 • underside datum","−340 mm"],["A1 • shelf underside","−132 mm"],["Boathook","Under aft cushions"]])
            note(x,"The hook lives aft because it fits there. The thing one wants to hook is invariably at the other end. I have put a tread between the solar panels for this reason.")
        "log":
            paper(x,"A loose sheet, today","LOG–01")
            mono(x,171,"LIVE    /    "+NAMES[current].to_upper(),18,RED)
            table(x,208,[["Under "+b.point_name(),"%.3f m"%b.clearance],["Running mass","%.1f kg"%b.mass],
                ["Motor","%.0f W"%b.motor],["Panels","%.0f W"%b.solar],["Bank • net","%+.0f W"%b.net],
                ["Charge","%.0f of %.0f Wh"%[b.wh,b.capacity]],["Through water","%.2f kn"%(b.stw*b.KNOTS)],
                ["Over ground","%.2f kn"%(b.velocity.length()*b.KNOTS)]])
            para(x,482,"The chart screen is north up. Compare the two speeds before blaming the motor. The tide can be doing half the work, in either direction.",W,18,INK,535)
            note(x,"I meant to keep a log of every voyage. So far I have a very complete record of the battery and no idea what day it was that we saw the seals.")
