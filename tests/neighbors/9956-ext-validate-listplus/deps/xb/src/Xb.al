// A second app that extends the dependency's page "N9956 XA ListPlus Two"; the neighbor app extends it too.
pageextension 50905 "N9956 XB Ext" extends "N9956 XA ListPlus Two"
{
    layout { modify(ViewBy) { trigger OnAfterValidate() begin Log.Add('xb.after.ViewBy(' + Format(ViewBy) + ')'); end; } }
    var Log: Codeunit "N9956 Log";
}
