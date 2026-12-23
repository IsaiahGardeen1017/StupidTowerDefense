import {spawn} from 'node:child_process'
import {createInterface} from 'node:readline'
import assert from 'node:assert/strict'

async function simulate(defend){
  const child=spawn(process.platform === 'win32' ? './match.exe' : './match')
  const send=(...bytes)=>child.stdin.write(Buffer.from(bytes))
  const lines=createInterface({input:child.stdout})
  try {
    send(2,4,1,2) // road
    if(defend) send(2,2,3,2,2,2,3,2,2,5,6,2)
    send(1,0)
    for await(const line of lines){
      const state=JSON.parse(line)
      const [me,bot]=state.sides
      if(state.tick===1){
        assert.equal(me.gold,defend?5:125)
        assert.equal(bot.towers.length,1)
        assert.equal(me.units.length,1)
      }
      if(state.result){
        console.log(state.result,state.tick,state.round,me.hp,bot.hp)
        return state.result
      }
      assert(state.tick<12000)
      if(defend && me.gold>=30)send(4,Math.floor(state.tick/150)%2)
      send(0)
    }
    assert.fail('engine stopped early')
  } finally {child.kill()}
}
assert.equal(await simulate(false),2)
assert.equal(await simulate(true),1)
