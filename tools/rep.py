import sys
def rep(path, pairs):
    s=open(path,newline='',encoding='utf-8').read()
    nl='\r\n' if '\r\n' in s else '\n'
    s=s.replace('\r\n','\n')
    for a,b in pairs:
        assert s.count(a)==1, (path, s.count(a), a[:70])
        s=s.replace(a,b)
    open(path,'w',newline='',encoding='utf-8').write(s.replace('\n',nl))
