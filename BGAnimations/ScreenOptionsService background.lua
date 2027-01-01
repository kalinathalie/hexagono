-- The operator's options: the hall of the other menus, darker, so the small text reads well
return Def.ActorFrame {
    LoadActor("AnimatedBackground"),
    Def.Quad { InitCommand=function(self) self:FullScreen():diffuse(color("0,0,0,0.55")) end },
}
