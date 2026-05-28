-- owner config
local OWNER = "airball"
local TITLE = "🌈 Rainbow GUI"
local VER   = "v3.1"

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local pGui = player:WaitForChild("PlayerGui")
local Cam = workspace.CurrentCamera

local CFG = {
	espEnabled=false, espBoxes=false, espNames=false, espDist=false, espHealth=false, espTeam=false, espMaxDist=1000,
	flySpeed=50,
	rangeLevel=1, rangeEnabled=false,
	ringEnabled=false, ringRadius=150,
	ringKEnabled=false, ringKVisible=true, ringKDmg=30, ringKCooldown=0.8,
	walkSpeed=16, jumpPower=50, noclip=false, infJump=false,
	xhairOn=true, xhairStyle=1, xhairSize=10, xhairThick=1, xhairColor=Color3.fromRGB(255,255,255),
	rainbowOn=true, opacity=0.25,
	keyToggle=Enum.KeyCode.RightControl, keyCursorTP=Enum.KeyCode.G, keyFly=Enum.KeyCode.H, keyPanic=Enum.KeyCode.P,
}

-- drawing (must be before GUI)
local espObjects = {}
local CH = {}
for i=1,4 do local l=Drawing.new("Line"); l.Visible=false; l.Thickness=1; l.ZIndex=10; CH[i]=l end
local CH_CIRCLE = Drawing.new("Circle"); CH_CIRCLE.Visible=false; CH_CIRCLE.Filled=false; CH_CIRCLE.NumSides=32; CH_CIRCLE.ZIndex=10
local CH_DOT = Drawing.new("Circle"); CH_DOT.Visible=false; CH_DOT.Filled=true; CH_DOT.NumSides=16; CH_DOT.ZIndex=10; CH_DOT.Radius=2
local RING = Drawing.new("Circle"); RING.Visible=false; RING.Filled=false; RING.Thickness=2; RING.NumSides=64
local RING_DOT = Drawing.new("Circle"); RING_DOT.Visible=false; RING_DOT.Filled=false; RING_DOT.NumSides=16; RING_DOT.Radius=4; RING_DOT.Color=Color3.fromRGB(180,100,255)
local RINGK = Drawing.new("Circle"); RINGK.Visible=false; RINGK.Filled=false; RINGK.Thickness=2; RINGK.NumSides=64; RINGK.Color=Color3.fromRGB(255,60,60)
local RINGK_INNER = Drawing.new("Circle"); RINGK_INNER.Visible=false; RINGK_INNER.Filled=true; RINGK_INNER.NumSides=32; RINGK_INNER.Radius=3; RINGK_INNER.Color=Color3.fromRGB(255,80,80)

local flyEnabled=false; local flyBV,flyBG=nil,nil
local noclipConn,infJumpConn=nil,nil
local reachCD=false; local lockedTarget=nil
local chatLog={}; local waypoints={}
local allStrokeGrads={}
local ringLockLbl,chatScroll,wptList=nil,nil,nil
local ringKCDMap={}

local rbSeq = ColorSequence.new({
	ColorSequenceKeypoint.new(0,Color3.fromRGB(255,0,0)),
	ColorSequenceKeypoint.new(0.17,Color3.fromRGB(255,127,0)),
	ColorSequenceKeypoint.new(0.33,Color3.fromRGB(255,255,0)),
	ColorSequenceKeypoint.new(0.5,Color3.fromRGB(0,255,0)),
	ColorSequenceKeypoint.new(0.67,Color3.fromRGB(0,127,255)),
	ColorSequenceKeypoint.new(0.83,Color3.fromRGB(75,0,130)),
	ColorSequenceKeypoint.new(1,Color3.fromRGB(148,0,211)),
})

-- helpers
local function corner(p,r) Instance.new("UICorner",p).CornerRadius=UDim.new(0,r) end
local function stroke(p,th,tr)
	local s=Instance.new("UIStroke",p); s.Thickness=th; s.Transparency=tr
	local g=Instance.new("UIGradient",s); g.Color=rbSeq; g.Rotation=45
	table.insert(allStrokeGrads,g); return g
end
local function lbl(parent,txt,size,font,col,ax)
	local l=Instance.new("TextLabel",parent); l.BackgroundTransparency=1; l.Text=txt
	l.TextSize=size or 11; l.Font=font or Enum.Font.Gotham
	l.TextColor3=col or Color3.fromRGB(215,215,215)
	l.TextXAlignment=ax or Enum.TextXAlignment.Left; l.TextWrapped=true; return l
end
local function secHead(p,y,t)
	local l=lbl(p,t,9,Enum.Font.GothamBold,Color3.fromRGB(120,120,120))
	l.Size=UDim2.new(1,-10,0,13); l.Position=UDim2.fromOffset(5,y); return l
end
local function line(p,y)
	local f=Instance.new("Frame",p); f.Size=UDim2.new(1,-10,0,1); f.Position=UDim2.fromOffset(5,y)
	f.BackgroundColor3=Color3.fromRGB(50,50,50); f.BorderSizePixel=0
end
local function btn(p,x,y,w,h,t,bg,ts)
	local b=Instance.new("TextButton",p); b.Position=UDim2.fromOffset(x,y); b.Size=UDim2.fromOffset(w,h)
	b.BackgroundColor3=bg or Color3.fromRGB(55,55,55); b.BackgroundTransparency=0.25; b.Text=t
	b.TextColor3=Color3.fromRGB(255,255,255); b.TextSize=ts or 10; b.Font=Enum.Font.GothamBold
	b.AutoButtonColor=true; corner(b,5); return b
end
local function toggle(p,y,labelTxt,default,cb)
	local row=Instance.new("Frame",p); row.Size=UDim2.new(1,0,0,26); row.Position=UDim2.fromOffset(0,y); row.BackgroundTransparency=1
	local l=lbl(row,labelTxt,11); l.Size=UDim2.new(1,-46,1,0); l.Position=UDim2.fromOffset(8,0)
	local track=Instance.new("Frame",row); track.Size=UDim2.fromOffset(30,16); track.Position=UDim2.new(1,-36,0.5,0)
	track.AnchorPoint=Vector2.new(0,0.5); track.BackgroundColor3=default and Color3.fromRGB(0,200,100) or Color3.fromRGB(70,70,70); corner(track,100)
	local knob=Instance.new("Frame",track); knob.Size=UDim2.fromOffset(12,12)
	knob.Position=default and UDim2.fromOffset(16,2) or UDim2.fromOffset(2,2); knob.BackgroundColor3=Color3.fromRGB(255,255,255); corner(knob,100)
	local state=default
	local hit=Instance.new("TextButton",track); hit.Size=UDim2.fromScale(1,1); hit.BackgroundTransparency=1; hit.Text=""
	hit.MouseButton1Click:Connect(function()
		state=not state; track.BackgroundColor3=state and Color3.fromRGB(0,200,100) or Color3.fromRGB(70,70,70)
		knob.Position=state and UDim2.fromOffset(16,2) or UDim2.fromOffset(2,2); if cb then cb(state) end
	end)
	return function(v)
		state=v; track.BackgroundColor3=v and Color3.fromRGB(0,200,100) or Color3.fromRGB(70,70,70)
		knob.Position=v and UDim2.fromOffset(16,2) or UDim2.fromOffset(2,2); if cb then cb(v) end
	end
end
local function slider(p,y,pfx,minV,maxV,default,col,cb)
	local head=secHead(p,y,pfx..tostring(default))
	local track=Instance.new("TextButton",p); track.Size=UDim2.new(1,-10,0,8); track.Position=UDim2.fromOffset(5,y+15)
	track.BackgroundColor3=Color3.fromRGB(40,40,40); track.Text=""; track.AutoButtonColor=false; corner(track,100)
	local fill=Instance.new("Frame",track); fill.Size=UDim2.fromScale(math.clamp((default-minV)/(maxV-minV),0,1),1)
	fill.BackgroundColor3=col; corner(fill,100)
	local drag=false
	track.MouseButton1Down:Connect(function() drag=true end)
	UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end end)
	UIS.InputChanged:Connect(function(i)
		if drag and i.UserInputType==Enum.UserInputType.MouseMovement then
			local r=math.clamp((i.Position.X-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1)
			fill.Size=UDim2.fromScale(r,1); local v=math.floor(r*(maxV-minV)+minV)
			head.Text=pfx..tostring(v); if cb then cb(v) end
		end
	end)
	return head,fill
end
local function tbox(p,x,y,w,h,ph)
	local b=Instance.new("TextBox",p); b.Position=UDim2.fromOffset(x,y); b.Size=UDim2.fromOffset(w,h)
	b.BackgroundColor3=Color3.fromRGB(28,28,28); b.BackgroundTransparency=0.2; b.Text=""
	b.PlaceholderText=ph; b.PlaceholderColor3=Color3.fromRGB(90,90,90)
	b.TextColor3=Color3.fromRGB(225,225,225); b.TextSize=10; b.Font=Enum.Font.Gotham
	b.ClearTextOnFocus=false; corner(b,5); stroke(b,1,0.6); return b
end

-- esp
local function espColor(t)
	if CFG.espTeam then return t.Team==player.Team and Color3.fromRGB(0,255,80) or Color3.fromRGB(255,60,60) end
	return Color3.fromHSV((tick()*0.15+(player.UserId%10)*0.1)%1,1,1)
end
local function espRemove(t) local e=espObjects[t]; if not e then return end; for _,v in pairs(e) do pcall(function() v:Remove() end) end; espObjects[t]=nil end
local function espCreate(t)
	if t==player then return end; espRemove(t)
	local function D(k) return Drawing.new(k) end
	local box=D("Square"); box.Visible=false; box.Thickness=1.5; box.Filled=false; box.ZIndex=5
	local nm=D("Text"); nm.Visible=false; nm.Size=13; nm.Center=true; nm.Outline=true; nm.OutlineColor=Color3.new(0,0,0); nm.ZIndex=6
	local ds=D("Text"); ds.Visible=false; ds.Size=11; ds.Center=true; ds.Outline=true; ds.OutlineColor=Color3.new(0,0,0); ds.ZIndex=6; ds.Color=Color3.fromRGB(200,200,200)
	local hb=D("Square"); hb.Visible=false; hb.Filled=true; hb.ZIndex=5; hb.Color=Color3.new(0,0,0)
	local hf=D("Square"); hf.Visible=false; hf.Filled=true; hf.ZIndex=6
	espObjects[t]={box=box,name=nm,dist=ds,hBg=hb,hFill=hf}
end
local function espHide(e) for _,v in pairs(e) do v.Visible=false end end
local function espUpdate()
	if not CFG.espEnabled then for _,e in pairs(espObjects) do espHide(e) end; return end
	local mc=player.Character; local mr=mc and mc:FindFirstChild("HumanoidRootPart")
	for _,t in ipairs(Players:GetPlayers()) do
		if t==player then continue end
		if not espObjects[t] then espCreate(t) end
		local e=espObjects[t]; if not e then continue end
		local ch=t.Character; local hm=ch and ch:FindFirstChildOfClass("Humanoid")
		local rp=ch and ch:FindFirstChild("HumanoidRootPart"); local hd=ch and ch:FindFirstChild("Head")
		if not rp or not hd or not hm or hm.Health<=0 then espHide(e); continue end
		local dist=mr and (mr.Position-rp.Position).Magnitude or 0
		if dist>CFG.espMaxDist then espHide(e); continue end
		local tp,vis=Cam:WorldToViewportPoint(hd.Position+Vector3.new(0,hd.Size.Y/2,0))
		local bp=Cam:WorldToViewportPoint(rp.Position-Vector3.new(0,3,0))
		if not vis then espHide(e); continue end
		local sx,sy,ey=tp.X,tp.Y,bp.Y; local h=math.abs(ey-sy); local w=h*0.55; local col=espColor(t)
		if CFG.espBoxes then e.box.Size=Vector2.new(w,h); e.box.Position=Vector2.new(sx-w/2,sy); e.box.Color=col; e.box.Visible=true else e.box.Visible=false end
		if CFG.espNames then e.name.Text=t.DisplayName; e.name.Position=Vector2.new(sx,sy-16); e.name.Color=col; e.name.Visible=true else e.name.Visible=false end
		if CFG.espDist  then e.dist.Text=string.format("[%.0fm]",dist); e.dist.Position=Vector2.new(sx,ey+2); e.dist.Visible=true else e.dist.Visible=false end
		if CFG.espHealth then
			local hp=math.clamp(hm.Health/hm.MaxHealth,0,1); local bx=sx-w/2-6
			e.hBg.Size=Vector2.new(4,h); e.hBg.Position=Vector2.new(bx,sy); e.hBg.Visible=true
			local fh=h*hp; e.hFill.Size=Vector2.new(4,fh); e.hFill.Position=Vector2.new(bx,sy+(h-fh))
			e.hFill.Color=Color3.new(math.clamp(2*(1-hp),0,1),math.clamp(2*hp,0,1),0); e.hFill.Visible=true
		else e.hBg.Visible=false; e.hFill.Visible=false end
	end
	for t in pairs(espObjects) do if not Players:FindFirstChild(t.Name) then espRemove(t) end end
end
Players.PlayerAdded:Connect(function(p) task.wait(1); espCreate(p) end)
Players.PlayerRemoving:Connect(function(p) espRemove(p) end)
for _,p in ipairs(Players:GetPlayers()) do espCreate(p) end

-- crosshair — follows mouse
local function xhairUpdate()
	local mp=UIS:GetMouseLocation()
	local s=CFG.xhairSize; local th=CFG.xhairThick; local col=CFG.xhairColor; local gap=4
	for _,l in ipairs(CH) do l.Visible=false end; CH_CIRCLE.Visible=false; CH_DOT.Visible=false
	if not CFG.xhairOn then return end
	local st=CFG.xhairStyle
	if st==1 or st==4 then
		CH[1].From=mp+Vector2.new(-s,0); CH[1].To=mp+Vector2.new(-gap,0); CH[1].Thickness=th; CH[1].Color=col; CH[1].Visible=true
		CH[2].From=mp+Vector2.new(gap,0); CH[2].To=mp+Vector2.new(s,0);   CH[2].Thickness=th; CH[2].Color=col; CH[2].Visible=true
		CH[3].From=mp+Vector2.new(0,-s); CH[3].To=mp+Vector2.new(0,-gap); CH[3].Thickness=th; CH[3].Color=col; CH[3].Visible=true
		CH[4].From=mp+Vector2.new(0,gap); CH[4].To=mp+Vector2.new(0,s);   CH[4].Thickness=th; CH[4].Color=col; CH[4].Visible=true
	end
	if st==2 or st==4 then CH_DOT.Position=mp; CH_DOT.Color=col; CH_DOT.Radius=th+1; CH_DOT.Visible=true end
	if st==3 then CH_CIRCLE.Position=mp; CH_CIRCLE.Radius=s; CH_CIRCLE.Thickness=th; CH_CIRCLE.Color=col; CH_CIRCLE.Visible=true end
end

-- fly
local function flyEnable()
	local ch=player.Character; if not ch then return end
	local hrp=ch:FindFirstChild("HumanoidRootPart"); local hum=ch:FindFirstChildOfClass("Humanoid"); if not hrp or not hum then return end
	hum.PlatformStand=true
	flyBV=Instance.new("BodyVelocity"); flyBV.Velocity=Vector3.zero; flyBV.MaxForce=Vector3.new(1e5,1e5,1e5); flyBV.Parent=hrp
	flyBG=Instance.new("BodyGyro"); flyBG.MaxTorque=Vector3.new(1e5,1e5,1e5); flyBG.D=50; flyBG.CFrame=hrp.CFrame; flyBG.Parent=hrp
end
local function flyDisable()
	local ch=player.Character; if ch then local h=ch:FindFirstChildOfClass("Humanoid"); if h then h.PlatformStand=false end end
	if flyBV then flyBV:Destroy(); flyBV=nil end; if flyBG then flyBG:Destroy(); flyBG=nil end
end
player.CharacterAdded:Connect(function(c)
	if flyEnabled then task.wait(0.5); flyEnable() end
	local h=c:WaitForChild("Humanoid"); h.WalkSpeed=CFG.walkSpeed; h.JumpPower=CFG.jumpPower
end)

-- player helpers
local function setWS(v) CFG.walkSpeed=v; local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed=v end end
local function setJP(v) CFG.jumpPower=v; local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h then h.JumpPower=v end end
local function setNoclip(v)
	CFG.noclip=v; if noclipConn then noclipConn:Disconnect(); noclipConn=nil end
	if v then noclipConn=RunService.Stepped:Connect(function() local ch=player.Character; if not ch then return end; for _,p in ipairs(ch:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=false end end end)
	else local ch=player.Character; if ch then for _,p in ipairs(ch:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=true end end end end
end
local function setInfJump(v)
	CFG.infJump=v; if infJumpConn then infJumpConn:Disconnect(); infJumpConn=nil end
	if v then infJumpConn=UIS.JumpRequest:Connect(function() local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end) end
end

-- reach
local RC={hitbox=5,extra=3,baseF=10,maxF=80,cdBase=1,cdMin=0.3}
local function rcHB(l) return RC.hitbox+RC.extra*(l-1)/19 end
local function rcF(l) local t=(l-1)/19; return RC.baseF+(RC.maxF-RC.baseF)*t end
local function rcCD(l) local t=(l-1)/19; return RC.cdBase-(RC.cdBase-RC.cdMin)*t end
local function doSwing()
	if not CFG.rangeEnabled or reachCD then return end
	local ch=player.Character; if not ch then return end
	local hrp=ch:FindFirstChild("HumanoidRootPart"); if not hrp then return end
	reachCD=true; task.delay(rcCD(CFG.rangeLevel),function() reachCD=false end)
	for _,op in pairs(Players:GetPlayers()) do
		if op==player then continue end
		local oc=op.Character; if not oc then continue end
		local oh=oc:FindFirstChild("HumanoidRootPart"); local om=oc:FindFirstChildOfClass("Humanoid")
		if not oh or not om or om.Health<=0 then continue end
		if (hrp.Position-oh.Position).Magnitude<=rcHB(CFG.rangeLevel) then
			local dir=(oh.Position-hrp.Position).Unit; oh.AssemblyLinearVelocity=dir*rcF(CFG.rangeLevel)+Vector3.new(0,rcF(CFG.rangeLevel)*0.5,0)
		end
	end
end
UIS.InputBegan:Connect(function(i,gp)
	if gp then return end
	if i.UserInputType==Enum.UserInputType.MouseButton1 then local ch=player.Character; if ch and ch:FindFirstChildOfClass("Tool") then doSwing() end end
end)

-- chat
local function chatRebuild()
	if not chatScroll then return end
	for _,c in ipairs(chatScroll:GetChildren()) do if c:IsA("TextLabel") then c:Destroy() end end
	for i,e in ipairs(chatLog) do
		local l=lbl(chatScroll,string.format("[%s] 💬 %s: %s",e.t,e.n,e.m),10); l.Size=UDim2.new(1,-6,0,0); l.AutomaticSize=Enum.AutomaticSize.Y; l.LayoutOrder=i
	end
	task.defer(function() if chatScroll then chatScroll.CanvasPosition=Vector2.new(0,chatScroll.AbsoluteCanvasSize.Y) end end)
end
local function chatAdd(n,m) table.insert(chatLog,{n=n,m=m,t=os.date("%H:%M")}); if #chatLog>100 then table.remove(chatLog,1) end; chatRebuild() end
for _,p in ipairs(Players:GetPlayers()) do p.Chatted:Connect(function(m) chatAdd(p.DisplayName,m) end) end
Players.PlayerAdded:Connect(function(p) p.Chatted:Connect(function(m) chatAdd(p.DisplayName,m) end) end)

-- waypoints
local function wptRefresh()
	if not wptList then return end
	for _,c in ipairs(wptList:GetChildren()) do if not c:IsA("UIListLayout") then c:Destroy() end end
	if #waypoints==0 then local l=lbl(wptList,"No waypoints saved yet.",10,nil,Color3.fromRGB(90,90,90),Enum.TextXAlignment.Center); l.Size=UDim2.new(1,0,0,26); return end
	for i,wp in ipairs(waypoints) do
		local row=Instance.new("Frame",wptList); row.Size=UDim2.new(1,0,0,28); row.BackgroundColor3=Color3.fromRGB(28,28,28); row.BackgroundTransparency=0.3; row.LayoutOrder=i; corner(row,5)
		local nl=lbl(row,"📍 "..wp.name,10); nl.Size=UDim2.new(1,-84,1,0); nl.Position=UDim2.fromOffset(8,0); nl.TextTruncate=Enum.TextTruncate.AtEnd
		local tp=btn(row,0,4,42,20,"🚀 TP",Color3.fromRGB(40,100,200),9); tp.Position=UDim2.new(1,-78,0,4)
		local del=btn(row,0,4,30,20,"✕",Color3.fromRGB(170,45,45),9); del.Position=UDim2.new(1,-32,0,4)
		tp.MouseButton1Click:Connect(function() local mr=player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if mr then mr.CFrame=wp.cf end end)
		del.MouseButton1Click:Connect(function() table.remove(waypoints,i); wptRefresh() end)
	end
end

-- GUI
local gui=Instance.new("ScreenGui"); gui.Name="RainbowGUI"; gui.ResetOnSpawn=false; gui.IgnoreGuiInset=true; gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
local win=Instance.new("Frame",gui); win.Name="Window"; win.Size=UDim2.fromOffset(300,390); win.Position=UDim2.fromScale(0.5,0.5)
win.AnchorPoint=Vector2.new(0.5,0.5); win.BackgroundColor3=Color3.fromRGB(16,16,16); win.BackgroundTransparency=CFG.opacity; corner(win,10)
local winGrad=Instance.new("UIGradient",win); winGrad.Color=rbSeq; winGrad.Rotation=45; stroke(win,2,0.15)

-- header
local header=Instance.new("Frame",win); header.Size=UDim2.new(1,0,0,46); header.BackgroundColor3=Color3.fromRGB(10,10,10); header.BackgroundTransparency=0.2; header.BorderSizePixel=0; corner(header,10)
local titleLbl=lbl(header,TITLE.."  "..VER,13,Enum.Font.GothamBold,Color3.fromRGB(255,255,255)); titleLbl.Size=UDim2.new(1,-80,0,20); titleLbl.Position=UDim2.fromOffset(10,4); titleLbl.TextTruncate=Enum.TextTruncate.AtEnd
local ownerLbl=lbl(header,"by "..OWNER,9,nil,Color3.fromRGB(130,130,130)); ownerLbl.Size=UDim2.new(1,-80,0,14); ownerLbl.Position=UDim2.fromOffset(10,26)
local renameBox=Instance.new("TextBox",header); renameBox.Size=UDim2.new(1,-80,0,20); renameBox.Position=UDim2.fromOffset(10,4); renameBox.BackgroundTransparency=1; renameBox.Text=""
renameBox.PlaceholderText="✏ Rename..."; renameBox.PlaceholderColor3=Color3.fromRGB(120,120,120); renameBox.TextColor3=Color3.fromRGB(255,255,180)
renameBox.TextSize=13; renameBox.Font=Enum.Font.GothamBold; renameBox.TextXAlignment=Enum.TextXAlignment.Left; renameBox.Visible=false; renameBox.ClearTextOnFocus=false
local closeB=btn(header,0,11,24,24,"✕",Color3.fromRGB(200,50,50),13); closeB.Position=UDim2.new(1,-30,0,11); corner(closeB,100)
local drag,dS,dP=false,nil,nil
header.InputBegan:Connect(function(i)
	if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=true; dS=i.Position; dP=win.Position
		i.Changed:Connect(function() if i.UserInputState==Enum.UserInputState.End then drag=false end end) end
end)
UIS.InputChanged:Connect(function(i)
	if drag and i.UserInputType==Enum.UserInputType.MouseMovement then local d=i.Position-dS; win.Position=UDim2.new(dP.X.Scale,dP.X.Offset+d.X,dP.Y.Scale,dP.Y.Offset+d.Y) end
end)
local lastClk=0
titleLbl.InputBegan:Connect(function(i)
	if i.UserInputType==Enum.UserInputType.MouseButton1 then local now=tick()
		if now-lastClk<0.4 then renameBox.Text=titleLbl.Text; renameBox.Visible=true; titleLbl.Visible=false; renameBox:CaptureFocus(); lastClk=0 else lastClk=now end end
end)
local function endRename() if renameBox.Text~="" then titleLbl.Text=renameBox.Text end; renameBox.Visible=false; titleLbl.Visible=true end
renameBox.FocusLost:Connect(endRename); renameBox.InputBegan:Connect(function(i) if i.KeyCode==Enum.KeyCode.Escape then endRename() end end)

-- tabs
local TAB_DEFS={
	{"🏠 Main",1},{"👁 ESP",1},{"🧍 Player",1},{"🌍 Tele",1},{"🗡 Reach",1},
	{"⚙ Settings",2},{"➕ Xhair",2},{"💬 Chat",2},{"📍 Wpts",2},{"🔴 Ring K",2},
}
local ROW_A_Y,ROW_B_Y,TAB_H,CONTENT_Y=46,68,20,92
local function makeBar(y) local f=Instance.new("Frame",win); f.Size=UDim2.new(1,-10,0,TAB_H); f.Position=UDim2.fromOffset(5,y); f.BackgroundTransparency=1; local ll=Instance.new("UIListLayout",f); ll.FillDirection=Enum.FillDirection.Horizontal; ll.Padding=UDim.new(0,2); ll.SortOrder=Enum.SortOrder.LayoutOrder; return f end
local barA=makeBar(ROW_A_Y); local barB=makeBar(ROW_B_Y)
local rA,rB=0,0; for _,d in ipairs(TAB_DEFS) do if d[2]==1 then rA+=1 else rB+=1 end end
local wA=math.floor((290-(rA-1)*2)/rA); local wB=math.floor((290-(rB-1)*2)/rB)
local content=Instance.new("Frame",win); content.Size=UDim2.new(1,-10,1,-(CONTENT_Y+5)); content.Position=UDim2.fromOffset(5,CONTENT_Y); content.BackgroundTransparency=1; content.ClipsDescendants=true
local tabBtns={}; local tabFrames={}
local function getTF(i) return tabFrames[i] end
for i,def in ipairs(TAB_DEFS) do
	local w=def[2]==1 and wA or wB
	local b=Instance.new("TextButton",def[2]==1 and barA or barB)
	b.Size=UDim2.fromOffset(w,TAB_H); b.BackgroundColor3=Color3.fromRGB(26,26,26); b.BackgroundTransparency=0.4
	b.Text=def[1]; b.TextColor3=Color3.fromRGB(160,160,160); b.TextSize=9; b.Font=Enum.Font.GothamBold; b.AutoButtonColor=true; b.LayoutOrder=i; corner(b,4); tabBtns[i]=b
	local f=Instance.new("Frame",content); f.Size=UDim2.fromScale(1,1); f.BackgroundColor3=Color3.fromRGB(18,18,18); f.BackgroundTransparency=0.3; f.Visible=(i==1); corner(f,7); tabFrames[i]=f
end
local function setTab(idx) for i,b in ipairs(tabBtns) do if i==idx then b.BackgroundColor3=Color3.fromRGB(50,50,50); b.BackgroundTransparency=0.1; b.TextColor3=Color3.fromRGB(255,255,255) else b.BackgroundColor3=Color3.fromRGB(26,26,26); b.BackgroundTransparency=0.4; b.TextColor3=Color3.fromRGB(160,160,160) end; tabFrames[i].Visible=(i==idx) end end
setTab(1); for i,b in ipairs(tabBtns) do b.MouseButton1Click:Connect(function() setTab(i) end) end

-- tab 1: main
do local f=getTF(1)
	local banner=Instance.new("Frame",f); banner.Size=UDim2.new(1,-10,0,46); banner.Position=UDim2.fromOffset(5,5); banner.BackgroundColor3=Color3.fromRGB(22,22,32); banner.BackgroundTransparency=0.2; corner(banner,6); stroke(banner,1,0.5)
	local bl=lbl(banner,TITLE.."  "..VER,13,Enum.Font.GothamBold,Color3.fromRGB(255,255,255)); bl.Size=UDim2.new(1,-10,0,18); bl.Position=UDim2.fromOffset(8,5)
	local ol=lbl(banner,"by "..OWNER.."  —  all features in tabs above.",9,nil,Color3.fromRGB(120,120,120)); ol.Size=UDim2.new(1,-10,0,14); ol.Position=UDim2.fromOffset(8,26)
	line(f,56); secHead(f,60,"⚡  QUICK TOGGLES")
	toggle(f,75,  "👁  ESP",        CFG.espEnabled,  function(v) CFG.espEnabled=v end)
	toggle(f,103, "🚀  Fly",        flyEnabled,      function(v) flyEnabled=v; if v then flyEnable() else flyDisable() end end)
	toggle(f,131, "🗡  Reach",      CFG.rangeEnabled,function(v) CFG.rangeEnabled=v end)
	toggle(f,159, "💫  Aim Ring",   CFG.ringEnabled, function(v) CFG.ringEnabled=v; if not v then lockedTarget=nil end end)
	toggle(f,187, "➕  Crosshair",  CFG.xhairOn,     function(v) CFG.xhairOn=v end)
	toggle(f,215, "🔴  Ring K",     CFG.ringKEnabled,function(v) CFG.ringKEnabled=v end)
end

-- tab 2: esp
do local f=getTF(2)
	secHead(f,6,"👁  ESP OPTIONS")
	toggle(f,20,"Enable ESP",CFG.espEnabled,function(v) CFG.espEnabled=v end); line(f,47)
	toggle(f,51, "📦 Boxes",     CFG.espBoxes,  function(v) CFG.espBoxes=v end)
	toggle(f,77, "🔤 Names",     CFG.espNames,  function(v) CFG.espNames=v end)
	toggle(f,103,"📏 Distance",  CFG.espDist,   function(v) CFG.espDist=v end)
	toggle(f,129,"❤️ Health Bar",CFG.espHealth, function(v) CFG.espHealth=v end)
	toggle(f,155,"🎯 Team Colors",CFG.espTeam,  function(v) CFG.espTeam=v end)
	line(f,184); slider(f,188,"📡 Max Distance: ",0,2000,1000,Color3.fromRGB(80,180,255),function(v) CFG.espMaxDist=v end)
end

-- tab 3: player
do local f=getTF(3)
	secHead(f,6,"🏃  MOVEMENT")
	slider(f,20,"🏃 Walk Speed: ",16,200,16,Color3.fromRGB(80,220,120),function(v) setWS(v) end)
	slider(f,48,"🦘 Jump Power: ",50,300,50,Color3.fromRGB(255,180,50),function(v) setJP(v) end)
	line(f,75); secHead(f,79,"🚀  FLY")
	local flyBtn=btn(f,5,93,280,26,"🚀  Fly: OFF",Color3.fromRGB(50,50,50),12)
	local function setFlyUI(v) flyEnabled=v; flyBtn.BackgroundColor3=v and Color3.fromRGB(30,145,80) or Color3.fromRGB(50,50,50); flyBtn.Text=v and "🚀  Fly: ON" or "🚀  Fly: OFF"; flyBtn.TextColor3=v and Color3.fromRGB(200,255,220) or Color3.fromRGB(215,215,215); if v then flyEnable() else flyDisable() end end
	flyBtn.MouseButton1Click:Connect(function() setFlyUI(not flyEnabled) end)
	slider(f,124,"⚡ Fly Speed: ",10,210,50,Color3.fromRGB(80,180,255),function(v) CFG.flySpeed=v end)
	line(f,152); secHead(f,156,"🧩  ABILITIES")
	toggle(f,170,"👻 Noclip",       CFG.noclip,  function(v) setNoclip(v) end)
	toggle(f,198,"♾ Infinite Jump", CFG.infJump, function(v) setInfJump(v) end)
	line(f,228); secHead(f,232,"⚡  QUICK ACTIONS")
	btn(f,5,246,138,24,"💀 Reset Char",Color3.fromRGB(170,60,45),10).MouseButton1Click:Connect(function() local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h then h.Health=0 end end)
	btn(f,147,246,138,24,"🪑 Sit",Color3.fromRGB(70,70,160),10).MouseButton1Click:Connect(function() local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h then h.Sit=not h.Sit end end)
	RunService.RenderStepped:Connect(function()
		if not flyEnabled or not flyBV or not flyBG then return end
		local ch=player.Character; local hrp=ch and ch:FindFirstChild("HumanoidRootPart"); if not hrp then return end
		local cf=Cam.CFrame; local mv=Vector3.zero
		if UIS:IsKeyDown(Enum.KeyCode.W)         then mv+=cf.LookVector end
		if UIS:IsKeyDown(Enum.KeyCode.S)         then mv-=cf.LookVector end
		if UIS:IsKeyDown(Enum.KeyCode.A)         then mv-=cf.RightVector end
		if UIS:IsKeyDown(Enum.KeyCode.D)         then mv+=cf.RightVector end
		if UIS:IsKeyDown(Enum.KeyCode.Space)     then mv+=Vector3.new(0,1,0) end
		if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then mv-=Vector3.new(0,1,0) end
		if mv.Magnitude>0 then mv=mv.Unit end; flyBV.Velocity=mv*CFG.flySpeed; flyBG.CFrame=cf
	end)
end

-- tab 4: teleport
do local f=getTF(4)
	secHead(f,6,"👥  TELEPORT TO PLAYER")
	local dropBg=Instance.new("Frame",f); dropBg.Size=UDim2.new(1,-10,0,22); dropBg.Position=UDim2.fromOffset(5,20); dropBg.BackgroundColor3=Color3.fromRGB(28,28,28); dropBg.BackgroundTransparency=0.2; corner(dropBg,5); stroke(dropBg,1,0.55)
	local dropLbl=lbl(dropBg,"  👤 Select a player...",10); dropLbl.Size=UDim2.new(1,-22,1,0); dropLbl.Position=UDim2.fromOffset(2,0)
	local dropArrow=lbl(dropBg,"▾",11,Enum.Font.GothamBold,Color3.fromRGB(130,130,130),Enum.TextXAlignment.Center); dropArrow.Size=UDim2.fromOffset(20,22); dropArrow.Position=UDim2.new(1,-20,0,0)
	local dropHit=Instance.new("TextButton",dropBg); dropHit.Size=UDim2.fromScale(1,1); dropHit.BackgroundTransparency=1; dropHit.Text=""
	local dropList=Instance.new("ScrollingFrame",f); dropList.Size=UDim2.new(1,-10,0,56); dropList.Position=UDim2.fromOffset(5,44); dropList.BackgroundColor3=Color3.fromRGB(20,20,20); dropList.BackgroundTransparency=0.15; dropList.BorderSizePixel=0; dropList.ScrollBarThickness=3; dropList.CanvasSize=UDim2.fromScale(1,0); dropList.AutomaticCanvasSize=Enum.AutomaticSize.Y; dropList.Visible=false; dropList.ClipsDescendants=true; dropList.ZIndex=12; corner(dropList,5)
	Instance.new("UIListLayout",dropList).Padding=UDim.new(0,1)
	local selPlayer=nil
	local function popDrop()
		for _,c in ipairs(dropList:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		local n=0
		for _,p in ipairs(Players:GetPlayers()) do
			if p==player then continue end; n+=1
			local e=Instance.new("TextButton",dropList); e.Size=UDim2.new(1,0,0,20); e.BackgroundColor3=Color3.fromRGB(28,28,28); e.BackgroundTransparency=0.2
			e.Text="  👤 "..p.DisplayName.." (@"..p.Name..")"; e.TextColor3=Color3.fromRGB(210,210,210); e.TextSize=10; e.Font=Enum.Font.Gotham; e.TextXAlignment=Enum.TextXAlignment.Left; e.AutoButtonColor=true; e.ZIndex=13; e.LayoutOrder=n
			e.MouseButton1Click:Connect(function() selPlayer=p; dropLbl.Text="  👤 "..p.DisplayName; dropList.Visible=false; dropArrow.Text="▾" end)
		end
		if n==0 then local el=lbl(dropList,"  No other players",10,nil,Color3.fromRGB(100,100,100)); el.Size=UDim2.new(1,0,0,20); el.ZIndex=13 end
	end
	dropHit.MouseButton1Click:Connect(function() dropList.Visible=not dropList.Visible; dropArrow.Text=dropList.Visible and "▴" or "▾"; if dropList.Visible then popDrop() end end)
	btn(f,5,104,280,22,"🚀 Teleport to Player",Color3.fromRGB(40,100,200),10).MouseButton1Click:Connect(function()
		if not (selPlayer and selPlayer.Character) then return end
		local r=selPlayer.Character:FindFirstChild("HumanoidRootPart"); local mr=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if r and mr then mr.CFrame=r.CFrame+Vector3.new(2,0,0) end
	end)
	line(f,130); secHead(f,134,"📌  TELEPORT TO COORDS")
	local xB=tbox(f,5,148,88,22,"X"); local yB=tbox(f,99,148,88,22,"Y"); local zB=tbox(f,193,148,88,22,"Z")
	btn(f,5,174,280,22,"📌 Teleport to XYZ",Color3.fromRGB(45,155,95),10).MouseButton1Click:Connect(function()
		local x,y,z=tonumber(xB.Text),tonumber(yB.Text),tonumber(zB.Text)
		if x and y and z then local mr=player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if mr then mr.CFrame=CFrame.new(x,y,z) end end
	end)
	local savedCF=nil
	local svB=btn(f,5,200,136,22,"💾 Save Position",Color3.fromRGB(90,70,170),10)
	local rtB=btn(f,149,200,136,22,"↩ Return",Color3.fromRGB(155,75,75),10)
	svB.MouseButton1Click:Connect(function() local mr=player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if mr then savedCF=mr.CFrame; svB.Text="✔ Saved!"; task.delay(1.5,function() svB.Text="💾 Save Position" end) end end)
	rtB.MouseButton1Click:Connect(function() if savedCF then local mr=player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if mr then mr.CFrame=savedCF end end end)
	line(f,226); secHead(f,230,"🖱  CURSOR TELEPORT  [G]")
	local ctpOn=false
	local ctpBtn=btn(f,5,244,280,22,"🖱 Cursor TP: OFF  (G)",Color3.fromRGB(50,50,50),10)
	local function setCTP(v) ctpOn=v; ctpBtn.BackgroundColor3=v and Color3.fromRGB(30,145,80) or Color3.fromRGB(50,50,50); ctpBtn.Text=v and "🖱 Cursor TP: ON  (G)" or "🖱 Cursor TP: OFF  (G)"; ctpBtn.TextColor3=v and Color3.fromRGB(200,255,220) or Color3.fromRGB(215,215,215) end
	ctpBtn.MouseButton1Click:Connect(function() setCTP(not ctpOn) end)
	UIS.InputBegan:Connect(function(i,gp)
		if gp then return end
		if i.KeyCode==CFG.keyCursorTP and ctpOn then
			local ray=Cam:ScreenPointToRay(UIS:GetMouseLocation().X,UIS:GetMouseLocation().Y)
			local rp=RaycastParams.new(); rp.FilterDescendantsInstances={player.Character}; rp.FilterType=Enum.RaycastFilterType.Exclude
			local res=workspace:Raycast(ray.Origin,ray.Direction*2000,rp)
			if res then local mr=player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if mr then mr.CFrame=CFrame.new(res.Position+Vector3.new(0,3,0)) end end
		end
	end)
end

-- tab 5: reach + ring
do local f=getTF(5)
	secHead(f,6,"🗡  REACH SETTINGS")
	local rdsp=Instance.new("TextLabel",f); rdsp.Size=UDim2.new(1,-10,0,26); rdsp.Position=UDim2.fromOffset(5,20); rdsp.BackgroundColor3=Color3.fromRGB(28,28,28); rdsp.BackgroundTransparency=0.2; rdsp.TextColor3=Color3.fromRGB(255,255,255); rdsp.Font=Enum.Font.GothamBold; rdsp.TextSize=13; rdsp.Text="Range: 1 / 20"; rdsp.TextXAlignment=Enum.TextXAlignment.Center; corner(rdsp,5)
	local mB=btn(f,5,50,56,22,"➖",Color3.fromRGB(175,45,45),18); local pB=btn(f,229,50,56,22,"➕",Color3.fromRGB(45,175,45),18)
	local rbg=Instance.new("TextButton",f); rbg.Size=UDim2.new(1,-10,0,8); rbg.Position=UDim2.fromOffset(5,77); rbg.BackgroundColor3=Color3.fromRGB(40,40,40); rbg.Text=""; rbg.AutoButtonColor=false; corner(rbg,100)
	local rfill=Instance.new("Frame",rbg); rfill.Size=UDim2.fromScale(0,1); rfill.BackgroundColor3=Color3.fromRGB(255,120,50); corner(rfill,100)
	local statsL=lbl(f,"Hitbox: 5.0  |  Force: 10  |  CD: 1.00s",9,nil,Color3.fromRGB(120,120,120)); statsL.Size=UDim2.new(1,-10,0,14); statsL.Position=UDim2.fromOffset(5,89)
	local rtog=btn(f,5,107,280,24,"⚔  Reach: OFF",Color3.fromRGB(50,50,50),11)
	lbl(f,"🖱 Left-click with a tool equipped to swing",9,nil,Color3.fromRGB(80,80,80)).Size=UDim2.fromOffset(280,14); f:FindFirstChildWhichIsA("TextLabel").Position=UDim2.fromOffset(5,136)
	local function updateRUI()
		local rel=(CFG.rangeLevel-1)/19; rdsp.Text="Range: "..CFG.rangeLevel.." / 20"; rfill.Size=UDim2.fromScale(rel,1)
		rfill.BackgroundColor3=Color3.new(math.clamp(rel*2,0,1),math.clamp(2-rel*2,0,1),0.1)
		statsL.Text=string.format("Hitbox: %.1f  |  Force: %.0f  |  CD: %.2fs",rcHB(CFG.rangeLevel),rcF(CFG.rangeLevel),rcCD(CFG.rangeLevel))
		if CFG.rangeEnabled then rtog.BackgroundColor3=Color3.fromRGB(30,145,80); rtog.Text="⚔  Reach: ON  ["..CFG.rangeLevel.."]"; rtog.TextColor3=Color3.fromRGB(200,255,220)
		else rtog.BackgroundColor3=Color3.fromRGB(50,50,50); rtog.Text="⚔  Reach: OFF"; rtog.TextColor3=Color3.fromRGB(215,215,215) end
	end
	mB.MouseButton1Click:Connect(function() if CFG.rangeLevel>1  then CFG.rangeLevel-=1; updateRUI() end end)
	pB.MouseButton1Click:Connect(function() if CFG.rangeLevel<20 then CFG.rangeLevel+=1; updateRUI() end end)
	rtog.MouseButton1Click:Connect(function() CFG.rangeEnabled=not CFG.rangeEnabled; updateRUI() end)
	local dragR=false; rbg.MouseButton1Down:Connect(function() dragR=true end)
	UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then dragR=false end end)
	UIS.InputChanged:Connect(function(i) if dragR and i.UserInputType==Enum.UserInputType.MouseMovement then CFG.rangeLevel=math.clamp(math.floor(math.clamp((i.Position.X-rbg.AbsolutePosition.X)/rbg.AbsoluteSize.X,0,1)*19)+1,1,20); updateRUI() end end)
	updateRUI()

	line(f,155); secHead(f,159,"💫  AIM RING")
	local ringTog=btn(f,5,173,280,24,"💫 Aim Ring: OFF",Color3.fromRGB(50,50,50),11)
	local function setRingUI(v) CFG.ringEnabled=v; ringTog.BackgroundColor3=v and Color3.fromRGB(30,145,80) or Color3.fromRGB(50,50,50); ringTog.Text=v and "💫 Aim Ring: ON" or "💫 Aim Ring: OFF"; ringTog.TextColor3=v and Color3.fromRGB(200,255,220) or Color3.fromRGB(215,215,215); if not v then lockedTarget=nil end end
	ringTog.MouseButton1Click:Connect(function() setRingUI(not CFG.ringEnabled) end)
	slider(f,202,"🔵 Ring Radius: ",50,450,150,Color3.fromRGB(180,100,255),function(v) CFG.ringRadius=v end)
	ringLockLbl=lbl(f,"🔓 No target locked",10,nil,Color3.fromRGB(120,120,120)); ringLockLbl.Size=UDim2.new(1,-10,0,16); ringLockLbl.Position=UDim2.fromOffset(5,230)

	RunService.RenderStepped:Connect(function()
		if not CFG.ringEnabled then RING.Visible=false; RING_DOT.Visible=false; return end
		local mp=UIS:GetMouseLocation(); RING.Radius=CFG.ringRadius; RING.Color=Color3.fromHSV((tick()*0.4)%1,1,1)
		RING.Position=mp; RING.Visible=true; RING_DOT.Position=mp; RING_DOT.Visible=true
		local best,bestD=nil,math.huge
		for _,t in ipairs(Players:GetPlayers()) do
			if t==player then continue end
			local ch=t.Character; local rp=ch and ch:FindFirstChild("HumanoidRootPart"); local hm=ch and ch:FindFirstChildOfClass("Humanoid")
			if not rp or not hm or hm.Health<=0 then continue end
			local sp,vis=Cam:WorldToViewportPoint(rp.Position); if not vis then continue end
			local d=(Vector2.new(sp.X,sp.Y)-mp).Magnitude
			if d<CFG.ringRadius and d<bestD then bestD=d; best=t end
		end
		if best~=lockedTarget then
			lockedTarget=best
			if lockedTarget and ringLockLbl then ringLockLbl.Text="🔒 Locked: "..lockedTarget.DisplayName; ringLockLbl.TextColor3=Color3.fromRGB(100,255,150); RING_DOT.Color=Color3.fromRGB(100,255,150)
			elseif ringLockLbl then ringLockLbl.Text="🔓 No target locked"; ringLockLbl.TextColor3=Color3.fromRGB(120,120,120); RING_DOT.Color=Color3.fromRGB(180,100,255) end
		end
		if lockedTarget then
			local ch2=lockedTarget.Character; local hd=ch2 and ch2:FindFirstChild("Head")
			if hd then local cc=Cam.CFrame; local lk=(hd.Position-cc.Position).Unit; Cam.CFrame=cc:Lerp(CFrame.new(cc.Position,cc.Position+lk),0.2) end
		end
	end)
end

-- tab 6: settings
do local f=getTF(6)
	secHead(f,6,"🎨  THEME PRESETS")
	local presets={{n="🌑 Dark",bg=Color3.fromRGB(16,16,16),op=0.25},{n="🌌 Midnight",bg=Color3.fromRGB(5,5,26),op=0.15},{n="🌿 Neon",bg=Color3.fromRGB(0,16,8),op=0.1},{n="☁ Light",bg=Color3.fromRGB(210,210,210),op=0.05}}
	for i,pr in ipairs(presets) do local x=5+((i-1)%2)*143; local y=20+math.floor((i-1)/2)*28; btn(f,x,y,139,24,pr.n,Color3.fromRGB(38,38,55),10).MouseButton1Click:Connect(function() win.BackgroundColor3=pr.bg; win.BackgroundTransparency=pr.op end) end
	line(f,78); toggle(f,82,"🌈 Rainbow gradient",CFG.rainbowOn,function(v) CFG.rainbowOn=v; winGrad.Enabled=v end)
	slider(f,112,"🌫 Opacity: ",0,9,3,Color3.fromRGB(180,180,255),function(v) win.BackgroundTransparency=v/10 end)
	line(f,138); secHead(f,142,"⌨  KEYBINDS — click to remap")
	local bindDefs={{"🪟 Toggle GUI","keyToggle"},{"🖱 Cursor TP","keyCursorTP"},{"🚀 Fly toggle","keyFly"},{"🚨 Panic","keyPanic"}}
	local remapping=nil
	for i,bd in ipairs(bindDefs) do
		local y=156+(i-1)*30
		local nl=lbl(f,bd[1],10); nl.Size=UDim2.fromOffset(165,14); nl.Position=UDim2.fromOffset(8,y+3)
		local kb=btn(f,178,y,108,20,tostring(CFG[bd[2]]):gsub("Enum%.KeyCode%.",""),Color3.fromRGB(38,38,60),9)
		local function ref() kb.Text=tostring(CFG[bd[2]]):gsub("Enum%.KeyCode%.",""); kb.BackgroundColor3=Color3.fromRGB(38,38,60); kb.TextColor3=Color3.fromRGB(210,210,210) end
		kb.MouseButton1Click:Connect(function() remapping=bd[2]; kb.Text="⌨ Press..."; kb.BackgroundColor3=Color3.fromRGB(100,70,15); kb.TextColor3=Color3.fromRGB(255,210,60) end)
		UIS.InputBegan:Connect(function(i2,gp) if remapping==bd[2] and not gp and i2.KeyCode~=Enum.KeyCode.Unknown then CFG[bd[2]]=i2.KeyCode; remapping=nil; ref() end end)
	end
	line(f,280)
	btn(f,5,284,140,24,"🔄 Reset Config",Color3.fromRGB(155,65,45),10).MouseButton1Click:Connect(function()
		CFG.espEnabled=false; CFG.espBoxes=false; CFG.espNames=false; CFG.espDist=false; CFG.espHealth=false; CFG.espTeam=false; CFG.espMaxDist=1000
		CFG.flySpeed=50; CFG.rangeLevel=1; CFG.rangeEnabled=false; CFG.ringEnabled=false; CFG.ringRadius=150
		CFG.ringKEnabled=false; CFG.ringKVisible=true; CFG.ringKDmg=30
		CFG.walkSpeed=16; CFG.jumpPower=50; CFG.noclip=false; CFG.infJump=false
		CFG.xhairOn=true; CFG.xhairStyle=1; CFG.xhairSize=10; CFG.xhairThick=1; CFG.xhairColor=Color3.fromRGB(255,255,255)
		CFG.rainbowOn=true; winGrad.Enabled=true; win.BackgroundColor3=Color3.fromRGB(16,16,16); win.BackgroundTransparency=0.25
		flyDisable(); flyEnabled=false; setNoclip(false); setInfJump(false)
	end)
	btn(f,149,284,141,24,"💾 Save Config",Color3.fromRGB(45,130,70),10).MouseButton1Click:Connect(function() end)
end
UIS.InputBegan:Connect(function(i,gp)
	if gp then return end
	if i.KeyCode==CFG.keyToggle then win.Visible=not win.Visible end
	if i.KeyCode==CFG.keyFly then flyEnabled=not flyEnabled; if flyEnabled then flyEnable() else flyDisable() end end
	if i.KeyCode==CFG.keyPanic then gui.Enabled=not gui.Enabled end
end)

-- tab 7: crosshair
do local f=getTF(7)
	secHead(f,6,"➕  CROSSHAIR"); toggle(f,20,"Enable Crosshair",CFG.xhairOn,function(v) CFG.xhairOn=v end); line(f,49)
	secHead(f,53,"🔷  STYLE")
	local sBtns={}
	local function updateSBtns() for si,sb in ipairs(sBtns) do sb.BackgroundColor3=si==CFG.xhairStyle and Color3.fromRGB(60,110,200) or Color3.fromRGB(36,36,54); sb.BackgroundTransparency=si==CFG.xhairStyle and 0.15 or 0.3 end end
	for i,s in ipairs({"✚ Cross","• Dot","○ Circle","✚ + Dot"}) do
		local x=5+((i-1)%2)*143; local y=67+math.floor((i-1)/2)*28
		local b=btn(f,x,y,139,24,s,Color3.fromRGB(36,36,54),10); table.insert(sBtns,b)
		b.MouseButton1Click:Connect(function() CFG.xhairStyle=i; updateSBtns() end)
	end
	updateSBtns()
	line(f,124); slider(f,128,"📏 Size: ",4,40,10,Color3.fromRGB(255,160,80),function(v) CFG.xhairSize=v end)
	slider(f,156,"🖊 Thickness: ",1,5,1,Color3.fromRGB(255,100,100),function(v) CFG.xhairThick=v end)
	line(f,182); secHead(f,186,"🎨  COLOR")
	local cols={{Color3.fromRGB(255,255,255),"⬜ White"},{Color3.fromRGB(255,50,50),"🔴 Red"},{Color3.fromRGB(50,255,100),"🟢 Green"},{Color3.fromRGB(255,220,50),"🟡 Yellow"},{Color3.fromRGB(80,160,255),"🔵 Blue"},{Color3.fromRGB(200,80,255),"🟣 Purple"}}
	for i,c in ipairs(cols) do local x=5+((i-1)%3)*96; local y=200+math.floor((i-1)/3)*28; btn(f,x,y,92,24,c[2],c[1],9).MouseButton1Click:Connect(function() CFG.xhairColor=c[1] end) end
end

-- tab 8: chat
do local f=getTF(8)
	secHead(f,6,"💬  CHAT SPY")
	lbl(f,"All player chat is logged in real time.",9,nil,Color3.fromRGB(80,80,80)).Size=UDim2.new(1,-10,0,12); f:FindFirstChildWhichIsA("TextLabel").Position=UDim2.fromOffset(5,21)
	chatScroll=Instance.new("ScrollingFrame",f); chatScroll.Size=UDim2.new(1,-10,0,225); chatScroll.Position=UDim2.fromOffset(5,35)
	chatScroll.BackgroundColor3=Color3.fromRGB(12,12,12); chatScroll.BackgroundTransparency=0.2; chatScroll.BorderSizePixel=0
	chatScroll.ScrollBarThickness=3; chatScroll.ScrollBarImageColor3=Color3.fromRGB(70,70,70)
	chatScroll.CanvasSize=UDim2.fromScale(1,0); chatScroll.AutomaticCanvasSize=Enum.AutomaticSize.Y; corner(chatScroll,5)
	local cll=Instance.new("UIListLayout",chatScroll); cll.Padding=UDim.new(0,2)
	local cp=Instance.new("UIPadding",chatScroll); cp.PaddingLeft=UDim.new(0,4); cp.PaddingTop=UDim.new(0,3)
	line(f,264); btn(f,5,268,280,24,"🗑 Clear Log",Color3.fromRGB(155,45,45),10).MouseButton1Click:Connect(function() chatLog={}; for _,c in ipairs(chatScroll:GetChildren()) do if c:IsA("TextLabel") then c:Destroy() end end end)
end

-- tab 9: waypoints
do local f=getTF(9)
	secHead(f,6,"📍  WAYPOINTS")
	local nameBox=tbox(f,5,20,188,24,"📍 Name this waypoint...")
	btn(f,197,20,93,24,"💾 Save",Color3.fromRGB(90,70,170),9).MouseButton1Click:Connect(function()
		local n=nameBox.Text~="" and nameBox.Text or ("WP "..tostring(#waypoints+1))
		local mr=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if mr then table.insert(waypoints,{name=n,cf=mr.CFrame}); nameBox.Text=""; wptRefresh() end
	end)
	line(f,48); wptList=Instance.new("ScrollingFrame",f); wptList.Size=UDim2.new(1,-10,0,232); wptList.Position=UDim2.fromOffset(5,52)
	wptList.BackgroundTransparency=1; wptList.BorderSizePixel=0; wptList.ScrollBarThickness=3; wptList.CanvasSize=UDim2.fromScale(1,0); wptList.AutomaticCanvasSize=Enum.AutomaticSize.Y
	Instance.new("UIListLayout",wptList).Padding=UDim.new(0,3)
	btn(f,5,288,280,24,"🗑 Clear All",Color3.fromRGB(155,45,45),10).MouseButton1Click:Connect(function() waypoints={}; wptRefresh() end)
	wptRefresh()
end

-- tab 10: ring k
do local f=getTF(10)
	secHead(f,6,"🔴  RING K — DAMAGE AURA")

	local statusLbl=lbl(f,"🔴 Ring K: OFF",13,Enum.Font.GothamBold,Color3.fromRGB(215,215,215),Enum.TextXAlignment.Center)
	statusLbl.Size=UDim2.new(1,-10,0,20); statusLbl.Position=UDim2.fromOffset(5,5)

	local mainTogBtn=btn(f,5,28,280,28,"🔴 Ring K: OFF",Color3.fromRGB(50,50,50),13)

	local function updateRKBtn()
		mainTogBtn.BackgroundColor3=CFG.ringKEnabled and Color3.fromRGB(180,30,30) or Color3.fromRGB(50,50,50)
		mainTogBtn.Text=CFG.ringKEnabled and "🔴 Ring K: ON" or "🔴 Ring K: OFF"
		mainTogBtn.TextColor3=CFG.ringKEnabled and Color3.fromRGB(255,200,200) or Color3.fromRGB(215,215,215)
	end
	mainTogBtn.MouseButton1Click:Connect(function() CFG.ringKEnabled=not CFG.ringKEnabled; updateRKBtn() end)

	line(f,62); secHead(f,66,"👁  RING VISIBILITY")
	toggle(f,80,"Show ring on screen",CFG.ringKVisible,function(v) CFG.ringKVisible=v end)
	lbl(f,"When off the ring is invisible but still deals damage.",9,nil,Color3.fromRGB(85,85,85)).Size=UDim2.new(1,-10,0,24); f:FindFirstChildWhichIsA("TextLabel").Position=UDim2.fromOffset(5,108)

	line(f,136); secHead(f,140,"💥  DAMAGE SETTINGS")
	local dmgLbl; dmgLbl,_=slider(f,154,"💥 Damage per hit: ",5,100,30,Color3.fromRGB(255,80,80),function(v) CFG.ringKDmg=v end)
	local cdLbl;  cdLbl,_ =slider(f,182,"⏱ Hit cooldown (ms): ",100,2000,800,Color3.fromRGB(255,160,50),function(v) CFG.ringKCooldown=v/1000 end)

	line(f,210); secHead(f,214,"📡  RING SIZE")
	slider(f,228,"🔵 Radius: ",50,500,150,Color3.fromRGB(255,100,100),function(v) CFG.ringRadius=v end)

	line(f,256); secHead(f,260,"ℹ️  INFO")
	lbl(f,"Players inside the ring take "..CFG.ringKDmg.." HP every "..CFG.ringKCooldown.."s.\nRing follows your mouse cursor.",9,nil,Color3.fromRGB(85,85,85)).Size=UDim2.new(1,-10,0,28); f:FindFirstChildWhichIsA("TextLabel").Position=UDim2.fromOffset(5,273)

	-- ring k render loop
	RunService.RenderStepped:Connect(function()
		if not CFG.ringKEnabled then RINGK.Visible=false; RINGK_INNER.Visible=false; return end
		local mp=UIS:GetMouseLocation()
		RINGK.Radius=CFG.ringRadius; RINGK.Position=mp
		-- pulse color
		local pulse=(math.sin(tick()*4)*0.5+0.5)
		RINGK.Color=Color3.fromRGB(255,math.floor(pulse*60),math.floor(pulse*60))
		RINGK.Thickness=1+pulse
		RINGK.Visible=CFG.ringKVisible
		RINGK_INNER.Position=mp; RINGK_INNER.Visible=CFG.ringKVisible

		-- damage players inside ring
		for _,t in ipairs(Players:GetPlayers()) do
			if t==player then continue end
			local ch=t.Character; local rp=ch and ch:FindFirstChild("HumanoidRootPart"); local hm=ch and ch:FindFirstChildOfClass("Humanoid")
			if not rp or not hm or hm.Health<=0 then continue end
			local sp,vis=Cam:WorldToViewportPoint(rp.Position); if not vis then continue end
			local d=(Vector2.new(sp.X,sp.Y)-mp).Magnitude
			if d<=CFG.ringRadius then
				local now=tick()
				local lastHit=ringKCDMap[t] or 0
				if now-lastHit>=CFG.ringKCooldown then
					ringKCDMap[t]=now
					hm.Health=math.max(0, hm.Health-CFG.ringKDmg)
				end
			end
		end
	end)
end

-- open button
local openBtn=Instance.new("TextButton",gui); openBtn.Size=UDim2.fromOffset(118,36); openBtn.Position=UDim2.fromScale(0.5,0.5); openBtn.AnchorPoint=Vector2.new(0.5,0.5)
openBtn.BackgroundColor3=Color3.fromRGB(16,16,16); openBtn.BackgroundTransparency=0.2; openBtn.Text="🌈 Open GUI"; openBtn.TextColor3=Color3.fromRGB(255,255,255); openBtn.TextSize=13; openBtn.Font=Enum.Font.GothamBold; openBtn.AutoButtonColor=true; openBtn.Visible=false; corner(openBtn,10); stroke(openBtn,2,0.3)
closeB.MouseButton1Click:Connect(function() win.Visible=false; openBtn.Visible=true end)
openBtn.MouseButton1Click:Connect(function() win.Visible=true; openBtn.Visible=false end)

-- main loop
local rot=0
RunService.RenderStepped:Connect(function(dt)
	rot=(rot+30*dt)%360
	if CFG.rainbowOn then winGrad.Rotation=rot; for _,g in ipairs(allStrokeGrads) do g.Rotation=rot end end
	espUpdate(); xhairUpdate()
end)

gui.Parent=pGui
