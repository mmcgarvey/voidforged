return function(s)
    assert(#s.keepers==6 and #s.pages>=6 and #s.pages<=12 and #s.facts>0)
    local used={}
    for i,p in ipairs(s.pages) do
        assert(s.keepers[p.answer] and #p.hints==3 and #p.clue>0 and #p.clue<120)
        assert(({direct=true,linked=true,decoy=true,pair=true})[p.kind])
        local _,n=p.fragment:gsub("\n","")
        assert(n>=1 and n<=3)
        for _,h in ipairs(p.hints) do assert(#h>0) end
        for _,k in ipairs(s.keepers) do assert(not p.clue:lower():find(k.name:lower(),1,true)) end
        if p.pair or p.kind=="pair" then
            local other=s.pages[p.pair]
            assert(other and other~=p and other.pair==i and other.answer==p.answer)
        end
        used[p.answer]=true
    end
    for i,k in ipairs(s.keepers) do assert(used[i] and #k.bio>0) end
    return s
end
