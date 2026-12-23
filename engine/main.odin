package main

import "core:os"
import "core:fmt"
import "core:encoding/json"

Point :: [2]f32
path := [?]Point{{4,0},{4,1},{1,1},{1,4},{7,4},{7,7},{4,7},{4,10}}
prices := [?]int{35,45,60,50}
Tower :: struct {
    x,y,kind,level,damage,kills,coins,ready: int,
    aim: Point,
}
Unit :: struct {
    p: Point,
    leg,hp,maxhp,slow,freeze,burn,source: int,
    speed: f32,
    wave: bool,
}
Side :: struct {
    hp, gold, queued, next_send, leaks: int,
    towers: [dynamic]Tower,
    units: [dynamic]Unit,
}
Match :: struct {
    sides: [2]Side,
    tick, round, left, next_wave, result: int,
    running: bool,
}
start :: proc() -> Match {
    m: Match
    for &s in m.sides {
        s.hp = 15
        s.gold = 125
    }
    return m
}
free :: proc(x,y:int) -> bool {
    if x<0 || x>=9 || y<0 || y>=11 {return false}
    for i in 1..<len(path) {
        a,b := path[i-1],path[i]
        if f32(x)>=min(a.x,b.x) && f32(x)<=max(a.x,b.x) &&
           f32(y)>=min(a.y,b.y) && f32(y)<=max(a.y,b.y) {return false}
    }
    return true
}
build :: proc(s:^Side,x,y,k:int) {
    if !free(x,y) || k<0 || k>=len(prices) || s.gold<prices[k] {return}
    for t in s.towers {if t.x==x && t.y==y {return}}
    s.gold-=prices[k]
    append(&s.towers,Tower{x=x,y=y,kind=k,level=1})
}
send :: proc(s:^Side) {
    if s.gold>=25 {
        s.gold-=25
        s.queued+=4
    }
}
spawn :: proc(s:^Side,r:int,wave:bool) {
    hp := 12+r*r*3
    append(&s.units,Unit{p=path[0],leg=1,hp=hp,maxhp=hp,wave=wave,speed=min(0.19,0.085+0.008*f32(r))})
}
hit :: proc(t:^Tower,u:^Unit,n:int) {
    t.damage+=min(n,u.hp)
    u.hp-=n
    if u.hp<=0 {t.kills+=1}
}
dist2 :: proc(a,b:Point)->f32 {
    d:=a-b
    return d.x*d.x+d.y*d.y
}
pos :: proc(t:Tower)->Point {return {f32(t.x),f32(t.y)}}
defend :: proc(s:^Side,tick:int) {
    for &t,i in s.towers {
        if t.kind==3 {
            if tick%40==0 {
                t.coins+=3*t.level
                s.gold+=3*t.level
            }
            continue
        }
        if tick<t.ready {continue}
        best := -1
        for u,j in s.units {
            if u.hp<=0 || dist2(u.p,pos(t))>6.25 {continue}
            if best<0 || u.leg>s.units[best].leg ||
               (u.leg==s.units[best].leg && dist2(u.p,path[u.leg])<dist2(s.units[best].p,path[u.leg])) {best=j}
        }
        if best<0 {continue}
        u:=&s.units[best]
        t.aim=u.p
        power:=10+5*(t.level-1)
        for a in s.towers {
            if a.kind==3 && dist2(pos(t),pos(a))<=6.25 {
                power+=2*a.level
                break
            }
        }
        t.ready=tick+10
        switch t.kind {
        case 0: u.slow=tick+35
        case 1: u.freeze=tick+7
        case 2:
            u.burn=tick+40
            u.source=i
        }
        hit(&t,u,power)
    }
    // Stable tower indices keep burn credit tied to the shooter.
    for j:=len(s.units)-1; j>=0; j-=1 {
        u:=&s.units[j]
        if u.hp>0 && tick<u.burn && tick%5==0 {hit(&s.towers[u.source],u,3)}
        if u.hp<=0 {unordered_remove(&s.units,j); continue}
        if tick<u.freeze {continue}
        speed:=u.speed
        if tick<u.slow {speed*=0.5}
        d:=path[u.leg]-u.p
        u.p.x+=clamp(d.x,-speed,speed)
        u.p.y+=clamp(d.y,-speed,speed)
        if u.p==path[u.leg] {
            u.leg+=1
            if u.leg==len(path) {
                s.hp=max(0,s.hp-1)
                s.leaks+=1
                unordered_remove(&s.units,j)
            }
        }
    }
}
step :: proc(m:^Match) {
    if !m.running || m.result!=0 {return}
    m.tick+=1
    n:=m.tick
    bot:=&m.sides[1]
    spots:=[?][2]int{{2,3},{6,5},{3,5}}
    if n%100==1 {
        i:=len(bot.towers)
        if i<len(spots) {build(bot,spots[i].x,spots[i].y,i%3)}
        else if n%200==1 {send(bot)}
    }
    if n>m.next_wave && m.next_wave>=0 {
        m.round+=1
        m.left=4+m.round
        m.next_wave=-1
    }
    if m.left>0 && n%12==1 {
        for &s in m.sides {spawn(&s,m.round,true)}
        m.left-=1
    }
    alive:=false
    for &s,i in m.sides {
        if n%20==0 {s.gold+=4}
        if s.queued>0 && n>=s.next_send {
            spawn(&m.sides[1-i],m.round,false)
            s.next_send=n+6
            s.queued-=1
        }
    }
    for &s in m.sides {
        defend(&s,n)
        for u in s.units {if u.wave {alive=true}}
    }
    if m.left==0 && !alive && m.next_wave<0 {m.next_wave=n+40}
    if m.sides[0].hp==0 {m.result=2}
    if m.sides[1].hp==0 {m.result= m.result==2 ? 3 : 1}
}
// Read raw command bytes so Windows treats 0x1a as a tower index.
read_byte :: proc() -> int {
    buf: [1]byte
    n, _ := os.read(os.stdin, buf[:])
    return n == 1 ? int(buf[0]) : -1
}

main :: proc() {
    m:=start()
    for {
        c:=read_byte()
        if c<0 {break}
        s:=&m.sides[0]
        switch c {
        case 0: step(&m)
        case 1: m.running=true
        case 2:
            x,y,k:=int(read_byte()),int(read_byte()),int(read_byte())
            if m.result==0 {build(s,x,y,k)}
        case 3: if m.running && m.result==0 {send(s)}
        case 4:
            i:=int(read_byte())
            if m.result==0 && i>=0 && i<len(s.towers) && s.gold>=30 {
                s.gold-=30
                s.towers[i].level+=1
            }
        }
        if c==0 {
            data,err:=json.marshal(m)
            assert(err==nil)
            fmt.println(string(data))
            delete(data)
            free_all(context.temp_allocator)
        }
    }
}
