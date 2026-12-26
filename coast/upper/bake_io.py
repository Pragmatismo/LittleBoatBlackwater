import gzip
def write(out,name,data):
    (out/(name+'.bin')).write_bytes(gzip.compress(data,compresslevel=6,mtime=0))
