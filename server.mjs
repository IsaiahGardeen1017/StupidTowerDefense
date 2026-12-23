import http from 'node:http'
import {readFileSync} from 'node:fs'
import {spawn} from 'node:child_process'
import {createInterface} from 'node:readline'
import {WebSocketServer} from 'ws'
const page=readFileSync('web/index.html')
const server=http.createServer((req,res)=>{
  res.writeHead(200,{'content-type':'text/html; charset=utf-8'})
  res.end(page)
})
const sockets=new WebSocketServer({server,maxPayload:32})
sockets.on('connection',socket=>{
  const game=spawn(process.platform === 'win32' ? './match.exe' : './match',[],{stdio:['pipe','pipe','inherit']})
  const write=bytes=>game.stdin.write(Buffer.from(bytes))
  let waiting=false
  const timer=setInterval(()=>{
    if(!waiting && socket.bufferedAmount<65536){
      waiting=true
      write([0])
    }
  },50)
  createInterface({input:game.stdout}).on('line',line=>{
    waiting=false
    socket.send(line)
  })
  game.on('exit',()=>socket.close())
  game.stdin.on('error',()=>socket.close())
  socket.on('error',()=>socket.terminate())
  socket.on('close',()=>{clearInterval(timer);game.kill()})
  socket.on('message',data=>{
    if([0,1,4,1,2][data[0]]===data.length && data.length)write(data)
  })
})
server.listen(3000,'0.0.0.0')
