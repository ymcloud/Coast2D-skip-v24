-- Replay the actual UI transform tracks for offline review, using the same art files.
do
    hud.Viewport.Size=Vector2.new(1340,647)
    profile.Story.Click.fire()
    local d=story.deck
    local s=d.focus
    local items,frames={},{}
    local function add(q,relative)
        items[#items+1]={q,relative}
    end
    add(d.halo)
    for _,q in ipairs(s.scene.tiles) do add(q,true) end
    add(s.scene.near,true)
    add(s.scene.far,true)
    for _,q in ipairs(s.scene.lights) do add(q,true) end
    add(s.scene.flower,true)
    add(s.scene.small,true)
    for _,q in ipairs(s.scene.seeds) do add(q,true) end
    add(s.trim,true)
    add(s.title,true)
    add(s.gate,true)
    add(s.rim,true)
    add(d.reflection)
    for _,q in ipairs(d.glints) do add(q) end
    add(d.hint)
    for n=1,180 do
        local list={}
        for i,entry in ipairs(items) do
            local q=entry[1]
            local x=q.Position.x-(entry[2] and 190 or 670)
            local y=q.Position.y-(entry[2] and 263 or 299)
            if q.Pivot.x==0 then x=x+q.Size.x/2 y=y+q.Size.y/2 end
            local scale=q.Scale and q.Scale.x or 1
            local info=n==1 and string.format(',"%s",%d,%d,%d',q.Icon or q.Title,q.Size.x,q.Size.y,q.FontSize or 0) or ""
            list[i]=string.format('[%.1f,%.1f,%.3f,%.2f,%.3f%s]',x,y,scale,q.Rotation or 0,q.Visible and (q.Alpha or 1) or 0,info)
        end
        frames[n]='['..table.concat(list,',')..']'
        run.RenderStepped.frame(1/30)
    end
    return '['..table.concat(frames,',')..']'
end
