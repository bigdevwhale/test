"""One stride of an adult walking in +Z. All positions are in metres.

The planted foot pivots about heel and toe. Swing uses a Hermite curve with
matching contact velocities. The knee is the forward solution of a two bone
IK chain. Bake affine skin transforms, including inverse rest transforms.
"""
from moving_mesh import *
from scipy.interpolate import CubicHermiteSpline

PELVIS,LOWER,CHEST,NECK,HEAD=range(5)
HOLD_ARM,HOLD_FORE,HOLD_HAND,FERRULE=range(17,21)
JOINTS=21
GRASP=vec(.212,.774,.016)
FRAMES=64
CYCLE=1.354
P=vec(0,.965,0)
WAIST=vec(0,1.103,.0)
C=vec(0,1.338,0)
N=vec(0,1.481,.0)
H=vec(0,1.543,.026)
FOOT_X=.097
ANKLE=.092
def joints(side):
    return range(5,11) if side==1 else range(11,17)

def rest(side):
    return (vec(.184*side,1.428,0.),vec(.224*side,1.126,-.019),
            vec(.236*side,.871,.009),vec(FOOT_X*side,.965,0.),
            vec(FOOT_X*side,.529,.015),vec(FOOT_X*side,ANKLE,0.))

def smooth(x):
    t=np.clip(x,0.,1.)
    return t*t*(3.-2*t)

def align(a,b):
    v=np.cross(normal(a),normal(b))
    return np.eye(3) if np.linalg.norm(v)<1.e-9 else rotation(v,math.atan2(np.linalg.norm(v),np.dot(normal(a),normal(b))))

def contact(t):
    angle=-.218*(1.-smooth(t/.122))+.852*smooth((t-.399)/.223)
    point=vec(0,ANKLE,CYCLE*(.271-t))
    r=vec(0,-ANKLE,-.063 if t<.299 else .174)
    point+=r-rotation(X,angle)@r
    return np.array([point[1],point[2],angle])
OFF=.61
flight=CubicHermiteSpline([OFF,.718,.819,.936,1.],
                          [contact(OFF),[.245,-.183,.797],[.146,.174,.149],[.108,.412,-.132],contact(0.)],
                          [(contact(OFF+1.e-5)-contact(OFF-1.e-5))/2.e-5,
                           [-.42,3.24,-3.275],[-.83,3.278,-5.75],[.043,.061,-2.36],[0.,-CYCLE,0.]])

def foot(side,phase):
    t=phase%1.
    y,z,a=contact(t) if t<=OFF else flight(t)
    turnout=.063+.018*math.sin(phase*math.tau)
    drift=.027*math.sin(math.pi*np.clip((t-OFF)/.39,0.,1.))**2
    # Toe-out moves the ankle laterally while the planted toe stays still.
    p=vec(side*(.079+drift+(.174-(rotation(X,a)@vec(0,-ANKLE,.174))[2])*turnout),y,z)
    return p,rotation(Y,turnout*side)@rotation(X,a)

def solve(t,walk=True):
    frame_=np.zeros((JOINTS,3,4),float)
    def place(i,bone,loc,rot):
        frame_[i,:,:3]=rot
        frame_[i,:,3]=loc-rot@bone
    angle=t*math.tau
    advance=math.cos(angle-.135)
    weight=math.sin(angle-.209)
    step=math.cos(2.*angle-.35)
    def ankle(side):
        if walk:return foot(side,t if side==1 else t+.5)
        return vec(side*.097,ANKLE,side*.061),rotation(Y,.117*side)
    def limit_height(height):
        for s in (-1,1):
            thigh,knee,shoe=rest(s)[3:]
            length=np.linalg.norm(knee-thigh)+np.linalg.norm(shoe-knee)
            hip=pelvis+pelvis_rot@(thigh-P)
            target,_=ankle(s)
            dist=(hip-target)*[1.,0.,1.]
            diff=math.sqrt(max(.1,(length-.0026)**2-np.dot(dist,dist)))
            height=min(height,target[1]+diff-(hip[1]-pelvis[1]))
        return height
    if walk:
        pelvis_rot=rotation(Y,-.143*advance)@rotation(Z,.061*weight)
        pelvis=vec(.031*weight,.921-.024*step,.0)
    else:
        pelvis_rot=rotation(Z,.008)
        pelvis=vec(.006,.957,0.)
    pelvis[1]=limit_height(pelvis[1])
    place(PELVIS,P,pelvis,pelvis_rot)
    def child(i,pivot,base,rot):
        p=frame_[base,:,:3]@pivot+frame_[base,:,3]
        place(i,pivot,p,rot)
        return p
    if walk:
        lean=rotation(X,.029+.014*math.sin(2*angle))
        torso=rotation(Y,.026*advance)@rotation(Z,-.048*weight)@lean
        chest=rotation(Y,.125*advance)@rotation(Z,-.061*weight)@lean
    else:torso=chest=rotation(Y,-.042)
    child(LOWER,WAIST,PELVIS,torso)
    child(CHEST,C,LOWER,chest)
    child(NECK,N,CHEST,rotation(Y,.073*advance)@rotation(X,.084))
    child(HEAD,H,NECK,rotation(Y,.048*advance)@rotation(X,.047+.011*step))
    for s in (-1,1):
        up,fore,hand,thigh,calf,shoe=joints(s)
        a,e,w,h,k,f=rest(s)
        swing=s*math.cos(angle-.141) if walk else 0.
        shoulder=rotation(Y,.074*advance)@rotation(Z,s*(.036+.018*step))@rotation(X,.147+.395*swing)
        elbow=shoulder@rotation(X,-.246+.077*swing)
        wrist=elbow@rotation(Z,-s*.057)@rotation(X,.069*swing)
        child(up,a,CHEST,shoulder)
        child(fore,e,up,elbow)
        child(hand,w,fore,wrist)
        hip=pelvis+pelvis_rot@(h-P)
        p,shoe_rot=ankle(s)
        axis=normal(p-hip)
        reach=np.linalg.norm(p-hip)
        a2=np.dot(h-k,h-k)
        b2=np.dot(f-k,f-k)
        length=(reach*reach+a2-b2)/(2.*reach)
        pole=vec(s*.107,0.,1.)
        towards=normal(pole-axis*np.dot(axis,pole))
        knee=hip+axis*length+towards*math.sqrt(max(.0,a2-length*length))
        place(thigh,h,hip,align(k-h,knee-hip))
        place(calf,k,knee,align(f-k,p-knee))
        place(shoe,f,p,shoe_rot)
    # A supported arm is an alternate chain with the same bind pose. The
    # hand and handle stay together even when the shoulders turn or rise.
    a,e,w=rest(1)[:3]
    hold_rot=rotation(Y,.034*advance)@rotation(Z,.071)@rotation(X,-.317+.031*step)
    fore_rot=align(w-e,vec(-.072,.068,.229-.006*advance))
    child(HOLD_ARM,a,CHEST,hold_rot)
    child(HOLD_FORE,e,HOLD_ARM,fore_rot)
    child(HOLD_HAND,w,HOLD_FORE,rotation(X,-1.69)@rotation(Y,-.16))
    handle=frame_[HOLD_HAND,:,:3]@GRASP+frame_[HOLD_HAND,:,3]
    tilt=rotation(Z,.182-.047*weight)@rotation(X,-.287+.043*advance)
    place(FERRULE,vec(0.,0.,0.),handle,tilt)
    return frame_

def validate():
    last=None
    distance=0.
    down=[]
    for t in np.arange(201)/200:
        frame_=solve(t)
        if last is not None:distance=max(distance,np.max(np.abs(frame_-last)))
        for s in (-1,1):
            up,fore,hand,thigh,calf,shoe=joints(s)
            a,e,w,h,k,f=rest(s)
            def q(j,p):return frame_[j,:,:3]@p+frame_[j,:,3]
            for i,j,pivot in [(thigh,calf,k),(calf,shoe,f),(up,fore,e),(fore,hand,w)]:
                assert np.linalg.norm(q(i,pivot)-q(j,pivot))<1.e-6
            foot_t=t if s==1 else (t+.5)%1
            if foot_t<=OFF:
                a=q(shoe,[.097*s,0.,-.063 if foot_t<.299 else .174])
                down.append(a[1])
        last=frame_
        a,e,w=rest(1)[:3]
        for j,k,h in [(CHEST,HOLD_ARM,a),(HOLD_ARM,HOLD_FORE,e),(HOLD_FORE,HOLD_HAND,w)]:
            assert np.linalg.norm((frame_[j]-frame_[k])@np.r_[h,1.])<1.e-6
        grip=frame_[HOLD_HAND]@np.r_[GRASP,1.]
        assert np.linalg.norm(grip-frame_[FERRULE,:,3])<1.e-6
        assert np.linalg.norm((frame_[FERRULE]@np.array([.0,.62,.0,1.]))[[0,2]])<.31
    assert max(np.abs(solve(1.)-solve(0.)).flat)<1.e-6
    assert np.max(np.abs(down))<1.e-6
    print('Max contact error %.8f, maximum pose change per .005 stride %.3f'%(np.max(np.abs(down)),distance))

def bake(f):
    validate()
    f.write(struct.pack('<IIf',JOINTS,FRAMES,CYCLE))
    poses=[solve(j/FRAMES) for j in range(FRAMES+1)]+[solve(.077,False)]
    f.write(np.stack(poses).astype('<f4').tobytes())

if __name__=='__main__':validate()
