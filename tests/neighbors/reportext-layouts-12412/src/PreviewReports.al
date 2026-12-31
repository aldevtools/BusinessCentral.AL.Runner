// Review round 1: Preview on the request page, and an Excel default layout next to extensions.
report 50140 "Pv Own Rdlc"
{
    DefaultLayout = RDLC;
    RDLCLayout = './l/pv140.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

report 50141 "Pv Ext Rdlc"
{
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 50141 "x Pv Ext Rdlc" extends "Pv Ext Rdlc"
{
    RDLCLayout = './l/pv141.rdlc';
    trigger OnPreReport() begin end;
}

report 50142 "Pv Ext Word"
{
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 50142 "x Pv Ext Word" extends "Pv Ext Word"
{
    WordLayout = './l/pv142.docx';
    trigger OnPreReport() begin end;
}

report 50143 "Pv Ext Excel"
{
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 50143 "x Pv Ext Excel" extends "Pv Ext Excel"
{
    rendering { layout(PvL) { Type = Excel; LayoutFile = './l/pv143.xlsx'; } }
}

report 50144 "Pv Own Excel"
{
    DefaultRenderingLayout = PvOwn;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
    rendering { layout(PvOwn) { Type = Excel; LayoutFile = './l/pv144.xlsx'; } }
    trigger OnInitReport() begin L.Add('Init'); end;
    trigger OnPreReport() begin L.Add('Pre'); end;
    var L: Codeunit "RLN Log";
}

reportextension 50144 "x Pv Own Excel" extends "Pv Own Excel"
{
    RDLCLayout = './l/px144.rdlc';
}

reportextension 50154 "y Pv Own Excel" extends "Pv Own Excel"
{
    trigger OnPreReport() begin M.Add('XPre'); end;
    var M: Codeunit "RLN Log";
}

report 50145 "Pv Split No Init"
{
    UseRequestPage = false;
    DefaultRenderingLayout = PvSplit;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
    rendering { layout(PvSplit) { Type = Excel; LayoutFile = './l/pv145.xlsx'; } }
}

reportextension 50145 "x Pv Split No Init" extends "Pv Split No Init"
{
    RDLCLayout = './l/px145.rdlc';
}

reportextension 50155 "y Pv Split No Init" extends "Pv Split No Init"
{
    trigger OnPreReport() begin M.Add('XPre'); end;
    var M: Codeunit "RLN Log";
}

// Two layout kinds at once: not measured, main's answer.
report 50146 "Pv Two Kinds"
{
    DefaultLayout = Word;
    WordLayout = './l/pv146.docx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 50146 "x Pv Two Kinds" extends "Pv Two Kinds"
{
    RDLCLayout = './l/px146.rdlc';
}

// Review round 4: a rendering default next to a rendering layout of an extension, run by variable.
report 50230 "Pc Dr Rdlc"
{
    DefaultRenderingLayout = PcOwn;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
    rendering { layout(PcOwn) { Type = RDLC; LayoutFile = './l/pc230.rdlc'; } }
}

reportextension 50230 "x Pc Dr Rdlc" extends "Pc Dr Rdlc"
{
    rendering { layout(PcL5) { Type = RDLC; LayoutFile = './l/px230.rdlc'; } }
}

report 50231 "Pc Dr Excel"
{
    DefaultRenderingLayout = PcOwn;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
    rendering { layout(PcOwn) { Type = Excel; LayoutFile = './l/pc231.xlsx'; } }
}

reportextension 50231 "x Pc Dr Excel" extends "Pc Dr Excel"
{
    rendering { layout(PcL6) { Type = RDLC; LayoutFile = './l/px231.rdlc'; } }
}
