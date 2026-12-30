-- Fixed test case. The renderer consumes positions, visibility and textures from Battle.lua.
do
    hud.Viewport.Size=Vector2.new(844,390)
    randomState=sampleSeed
    enterTest()
    effectsEnabled=true
    local frames={}
    local function capture()
        local data={}
        local function sprite(q,x,y,z,dir)
            if not q or not q.Visible or not q.Icon then return end
            local p=q.Position
            local s=q.Scale
            local w,h=q.Size.x,q.Size.y
            local flip=dir or 1
            if x and p then x=x+(p.x-84)*flip y=y+p.y-84 end
            if not x then x,y=p.x,p.y end
            data[#data+1]=string.format('["%s",%.1f,%.1f,%.1f,%.1f,%.2f,%.1f,%.2f,%.2f,%.2f]',q.Icon:sub(13),x,y,w,h,z or q.RenderIndex or 1,q.Rotation or 0,q.Alpha or 1,flip*(s and s.x or 1),s and s.y or 1)
        end
        local bars={}
        for i,v in ipairs(party) do
            local z=v.body.RenderIndex or 10
            local function layer(t,n)
                if t then sprite(t[t.index],v.drawX,v.drawY,z+n/10,v.side) end
            end
            if v.body.Visible then
                layer(v.pose,1) layer(v.prop,2)
                if v.recruit then layer(v.fx,3) end
                layer(v.basic.body,4) layer(v.basic.weapon,5) layer(v.basic.fx,6)
                layer(v.ult.body,7) layer(v.ult.weapon,8) layer(v.ult.fx,v.ult.front and 6 or 9) layer(v.ult.front,9)
                bars[#bars+1]=string.format('[%d,%d,%d,%d,%d,%d,%d]',i,round(v.drawX),round(v.drawY),v.barX,v.barY,v.life.Size.x,v.width)
            end
        end
        for _,q in pairs(combat.sprites) do sprite(q.pic) end
        for _,t in pairs(shots) do sprite(t[t.index]) end
        for _,pool in pairs(bursts) do for _,t in ipairs(pool) do sprite(t[t.index]) end end
        local pet=petViews[1].pose
        local q=pet[pet.index]
        data[#data+1]='["'..q.Icon:sub(13)..'",'..(640-formation[5][1])..','..formation[5][2]..',152,152,16,0,1,1,1]'
        local extra="null"
        if combat.queue then
            local v=combat.queue[1]
            local c=v.cut
            for _,t in ipairs({c.face,c.slash,c.wave}) do sprite(t[t.index]) end
            local l=c.title
            extra=string.format('["%s",%d,%d,%d,%.3f,%.2f,%d]',l.Title,l.Position.x,l.Position.y,l.FontSize,l.Alpha,l.Scale.x,v.side)
        end
        local hudpos=string.format('[%d,%d,%d,%d,%d,%d]',clock.Position.x,clock.Position.y,speed.Position.x,speed.Position.y,combat.skip.Position.x,combat.skip.Position.y)
        local outcome=result.Visible and string.format('["%s","%s"]',result.Verdict.Title,result.Summary.Title) or "null"
        frames[#frames+1]='['..tick..',['..table.concat(bars,',')..'],['..table.concat(data,',')..'],'..extra..','..hudpos..','..outcome..']'
    end
    if skipPreview then
        for i=1,1000 do
            run.RenderStepped.frame(.05)
            if combat.queue and combat.elapsed>=.32 then break end
        end
        assert(active and combat.skip.Visible and combat.queue)
        capture()
        combat.skip.Click.fire()
        assert(result.Visible and not active and not combat.queue)
        capture()
        return '['..table.concat(frames,',')..']'
    end
    for i,a in ipairs(party) do
        a.hp=round(a.max*(i==6 and .49 or i==2 and .61 or .8))
        a.dodge,a.crit,a.progress=0,0,-50000
        gain(a,30) bars(a)
    end
    local casts={[1]=8,[14]=1,[55]=3,[89]=4}
    for i=1,186 do
        if not combat.queue and casts[tick+1] then
            local v=party[casts[tick+1]]
            v.energy,v.progress=v.cost,2000-v.tempo
        end
        run.RenderStepped.frame(.05)
        if overlapPreview and i>=60 and i<=84 then
            local v=party[5]
            v.drawX=party[1].drawX+66
            v.drawY=party[1].drawY+2*(i-72)
            placeMeters()
            renderCombat()
        end
        capture()
        for _,a in ipairs(party) do a.progress=-50000 end
    end
    return '['..table.concat(frames,',')..']'
end
