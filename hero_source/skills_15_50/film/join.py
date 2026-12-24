from eng import *
A=['meteor','chain','frozen','surge','sage','wall','beam','starfall']; N=['raising','drain','spear','curse','sovereign','corpse','wraith','army']; O=S+'skf/out/'
def card(n,big,small,c):
    im=Image.new('RGB',(1920,1080),(12,12,17)); d=ImageDraw.Draw(im); f=font('Cinzel-Bold',120); g=font('Inter-SemiBold',40)
    d.text((960,480),big,font=f,fill=c,anchor='mm'); d.line((660,580,1260,580),fill=(197,163,106),width=3); d.text((960,640),small,font=g,fill=(225,220,208),anchor='mm'); im.save(O+n+'.card.png')
    subprocess.run(['ffmpeg','-y','-loglevel','error','-loop','1','-t','2.2','-r','30','-i',O+n+'.card.png','-vf','fade=in:0:9,fade=out:57:9','-c:v','libx264','-preset','veryfast','-crf','18','-pix_fmt','yuv420p',O+n+'.mp4'],check=True)
card('c1','Archmage','Skills from level 10 to level 50',(150,200,255)); card('c2','Necromancer','Skills from level 10 to level 50',(200,150,255))
open(O+'l.txt','w').write(''.join("file '%s.mp4'\n"%k for k in ['c1']+A+['c2']+N))
subprocess.run(['ffmpeg','-y','-loglevel','error','-f','concat','-safe','0','-i',O+'l.txt','-c:v','libx264','-preset','veryfast','-crf','23','-pix_fmt','yuv420p','-movflags','+faststart',S+'skf/all_skills_level_10_to_50.mp4'],check=True)
B={'meteor':3,'chain':4,'frozen':2,'surge':3,'sage':2,'wall':2,'beam':3,'starfall':6,'raising':2,'drain':2,'spear':2,'curse':3,'sovereign':4,'corpse':3,'wraith':4,'army':6}
o=Image.new('RGB',(1300,8*370+80),(12,12,17)); d=ImageDraw.Draw(o)
for x,n in ((325,'Archmage'),(975,'Necromancer')): d.text((x,40),n,font=font('Cinzel-Bold',44),fill=(242,222,170),anchor='mm')
for c,l in enumerate((A,N)):
    for r,k in enumerate(l): i=B[k]; o.paste(Image.open(O+k+'.png').crop((i%3*640,i//3*360,i%3*640+640,i//3*360+360)),(5+c*650,80+r*370))
o.save(S+'skf/all_skills_board.png')
