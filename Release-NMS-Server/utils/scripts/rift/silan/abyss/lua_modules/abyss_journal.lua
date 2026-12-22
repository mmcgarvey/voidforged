local C=require("abyss_config")
local J={}
-- Proof, chapter, prerequisite, activity type, goal, instructions.
J.rows={
    [0]={"lamp",1,-1,4,1,"Ask Keeper Seli at the Last Watch for a [patrol lamp]."},
    {"bell",1,0,4,1,"Hail the muffled bell."},
    {"floor",1,1,4,1,"Answer the lamp at the floor crack."},
    {"stone",2,-1,4,1,"Follow the carriers down the Resin Shelf. Inspect the milestone underside."},
    {"trail",2,3,4,1,"Follow the wet resin trail to the gallery."},
    {"mason",2,4,2,1,"Hail the blocked latch to challenge the Mason Below. Defeat it and retry here if needed."},
    {"latch",2,5,4,1,"Clear the blocked latch from the gallery."},
    {"ren",2,6,4,1,"Speak to Spearholder Ren in the Muster Hollow."},
    {"kami",3,-1,4,1,"Meet the Kami envoy on the Borrowed Road."},
    {"scar",3,8,4,1,"Inspect the rope scar in the bark."},
    {"karavan",3,-1,4,1,"Meet the Karavan envoy on the Glass Walk."},
    {"glass",3,10,4,1,"Turn the relay lens toward the resin house."},
    {"house",3,11,4,1,"Inspect the resin house for the return address."},
    {"findings",3,12,4,1,"Take both findings to Ren in the hollow."},
    {"root",4,-1,4,1,"Find the live root in the Muster Hollow."},
    {"bend",4,14,4,1,"Signal the first bearer at the sheltered bend."},
    {"shelf",4,15,4,1,"Pass the light on at the shelf bend."},
    {"exit",4,16,4,1,"Check the evacuation exit at the Last Watch."},
    {"roll",4,17,4,1,"Ask Seli to [check the roll]."},
    {"dispatch",5,-1,4,1,"Ask the Karavan envoy at the Binding Gate to [play the dispatch]."},
    {"spoken",5,19,4,1,"Tell the dispatch recording [Guilan. The road is open. Send the next company through.]"},
    {"reveal",5,20,4,1,"Ask the sealed gate [whose hand]."},
    {"clear",6,-1,4,1,"Ask Ren at the Last Watch if the hollow is clear."},
    {"brace_ready",6,22,4,1,"Ask the Kami envoy at the gate to [brace the arch]."},
    {"lens_ready",6,23,4,1,"Ask the Karavan envoy at the gate to [turn the lens]."},
    {"hand",6,24,2,1,"Gather at the gate. Have your leader tell the Kami envoy [turn the road]. Follow the signals and defeat the Hand. Retry at the envoy."},
    {"thread",6,25,4,1,"Pull the last thread from the return lens."},
    {"sealed",6,26,4,1,"Inspect the sealed gate."},
    {"report",7,-1,4,1,"Report the sealed crossing to Keeper Seli."},
    {"relay",7,28,4,1,"Hail the watch relay lever to hear Guilan."},
    {"severed_thread_flag",7,29,4,1,"Tell Seli [we still keep the gate]."},
}

-- Keep rows intact for the staged core's next-step hints and saved characters.
-- EQ allows 20 activities. Each counted activity covers consecutive proofs.
-- First proof index, last index, EQ step, prerequisite activity, instructions.
local groups={
    [0]={0,0,1,-1},
    {1,2,1,0,"Hail the muffled bell, then answer the lamp at the floor crack."},
    {3,4,2,-1,"Hail the milestone underside on the Resin Shelf, then the wet resin trail."},
    {5,5,2,2},
    {6,7,2,3,"Hail the blocked latch again, then speak to Spearholder Ren in the Muster Hollow."},
    {8,9,3,-1,"Meet the Kami envoy on the Borrowed Road and inspect the rope scar."},
    {10,12,3,-1,"Meet the Karavan envoy on the Glass Walk. Hail the relay lens, then the resin house."},
    -- A new step waits for BOTH parallel investigations.
    {13,13,4,-1},
    {14,16,4,7,"Hail the live root in the Muster Hollow, then the sheltered bend and the shelf bend."},
    {17,18,4,8,"Hail the evacuation exit at the Last Watch, then ask Seli to [check the roll]."},
    {19,20,5,-1,"Ask the Karavan envoy at the Binding Gate to [play the dispatch]. Hail the dispatch recording and repeat the message."},
    {21,21,5,10},
    {22,22,6,-1},
    {23,24,6,12,"At the gate ask the Kami envoy to [brace the arch], then the Karavan envoy to [turn the lens]."},
    {25,25,6,13},
    {26,26,6,14},
    {27,27,6,15},
    {28,28,7,-1},
    {29,29,7,17},
    {30,30,7,18}
}
J.activities={}
local cursor=0
for i=0,#groups do
    local first,last,step,req,text=unpack(groups[i])
    assert(first==cursor and last>=first and i<20 and req<i)
    local row=J.rows[first]
    local proofs={}
    for j=first,last do
        assert(J.rows[j][4]==row[4])
        proofs[#proofs+1]=J.rows[j][1]
    end
    J.activities[i]={proofs,step,req,row[4],#proofs,text or row[6]}
    cursor=last+1
end
assert(cursor==#J.rows+1)

function J.sync(Q,c,npc)
    local task=C.task_id
    if not Q.valid(task) or not Q.has(c,"accepted") or c:IsTaskCompleted(task) then return end
    if not c:IsTaskActive(task) then
        if not npc then return end
        c:AssignTask(task,npc:GetID(),true)
        if not c:IsTaskActive(task) then return end
    end
    local who=eq.get_initiator()
    local own=who and who.valid and who:CharacterID()==c:CharacterID()
    for i=0,#J.activities do
        local row=J.activities[i]
        local n=0
        for _,key in ipairs(row[1]) do n=n+Q.progress(c,key) end
        if n>0 and (own or row[5]==1) and c:IsTaskActivityActive(task,i) then
            local have=own and eq.get_task_activity_done_count(task,i) or 0
            if have>=0 and n>have then c:UpdateTaskActivity(task,i,n-have) end
        end
    end
end
return J
