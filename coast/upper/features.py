"""Extract local ways and named landmarks from the Essex OpenStreetMap PBF."""
import osmium,pyproj,json,sys
project=pyproj.Transformer.from_crs(4326,27700,always_xy=True)
data=[]
def inside(p):
    return p.valid() and .655<p.lon<.849 and 51.667<p.lat<51.76
class Reader(osmium.SimpleHandler):
    def node(self,n):
        if inside(n.location) and ('name' in n.tags or 'seamark:type' in n.tags):
            data.append([dict(n.tags),[list(map(round,project.transform(n.location.lon,n.location.lat)))]])
    def way(self,w):
        if not any(inside(n.location) for n in w.nodes):return
        pts=[(n.lon,n.lat) for n in w.nodes if n.location.valid()]
        if len(pts)<2:return
        x,y=project.transform(*zip(*pts))
        data.append([dict(w.tags),list(zip(map(round,x),map(round,y)))])
Reader().apply_file(sys.argv[1],locations=True)
json.dump(data,open('ways.json','w'))
