// Names: <base>x<extension>. N no layout, R W E a layout property, S<kind> a rendering section with that default, D<kind> a
// DefaultLayout, P ProcessingOnly, Q a request page; q an extension without a trigger, a comma two extensions.

// The reporter's three shapes (issue 12412).
report 50100 "RxRW"
{
    UseRequestPage = false;
    RDLCLayout = './l/rxrw.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    var L: Codeunit "RLN Log";
}
reportextension 50100 "x RxRW" extends "RxRW"
{
    WordLayout = './l/x100.docx';
    RDLCLayout = './l/x100.rdlc';
    dataset { modify(Row) { trigger OnAfterAfterGetRecord() begin M.Add('XRow'); end; } }
    var M: Codeunit "RLN Log";
}
report 50101 "QRxR"
{
    RDLCLayout = './l/qrxr.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    requestpage { SaveValues = true; layout { area(Content) { field(Opt; Opt) { ApplicationArea = All; } } } }
    trigger OnPreReport() begin L.Add('Pre' + Format(Opt, 0, 9)); end;
    var L: Codeunit "RLN Log"; Opt: Integer;
}
reportextension 50101 "x QRxR" extends "QRxR"
{
    RDLCLayout = './l/x101.rdlc';
    dataset { modify(Row) { trigger OnAfterAfterGetRecord() begin M.Add('XRow'); end; } }
    var M: Codeunit "RLN Log";
}
report 50102 "SRxR"
{
    UseRequestPage = false;
    DefaultRenderingLayout = R1;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    rendering { layout(R1) { Type = RDLC; LayoutFile = './l/srxr.rdlc'; } }
    var L: Codeunit "RLN Log";
}
reportextension 50102 "x SRxR" extends "SRxR"
{
    RDLCLayout = './l/x102.rdlc';
    dataset { modify(Row) { trigger OnAfterAfterGetRecord() begin M.Add('XRow'); end; } }
    var M: Codeunit "RLN Log";
}

// The kind from the report alone, the layout from anywhere.
report 50103 "WxR"
{
    UseRequestPage = false;
    WordLayout = './l/wxr.docx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    var L: Codeunit "RLN Log";
}
reportextension 50103 "x WxR" extends "WxR" { RDLCLayout = './l/x103.rdlc'; trigger OnPreReport() begin M.Add('XPre'); end; var M: Codeunit "RLN Log"; }
report 50104 "WxW"
{
    UseRequestPage = false;
    WordLayout = './l/wxw.docx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    var L: Codeunit "RLN Log";
}
reportextension 50104 "x WxW" extends "WxW" { WordLayout = './l/x104.docx'; trigger OnPreReport() begin M.Add('XPre'); end; var M: Codeunit "RLN Log"; }
report 50105 "SWxRW"
{
    UseRequestPage = false;
    DefaultRenderingLayout = W1;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    rendering { layout(W1) { Type = Word; LayoutFile = './l/swxrw.docx'; } }
    var L: Codeunit "RLN Log";
}
reportextension 50105 "x SWxRW" extends "SWxRW" { RDLCLayout = './l/x105.rdlc'; WordLayout = './l/x105.docx'; trigger OnPreReport() begin M.Add('XPre'); end; var M: Codeunit "RLN Log"; }
report 50106 "SExRW"
{
    UseRequestPage = false;
    DefaultRenderingLayout = E1;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    rendering { layout(E1) { Type = Excel; LayoutFile = './l/sexrw.xlsx'; } }
    var L: Codeunit "RLN Log";
}
reportextension 50106 "x SExRW" extends "SExRW" { RDLCLayout = './l/x106.rdlc'; WordLayout = './l/x106.docx'; trigger OnPreReport() begin M.Add('XPre'); end; var M: Codeunit "RLN Log"; }
report 50107 "PxR"
{
    UseRequestPage = false;
    ProcessingOnly = true;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    var L: Codeunit "RLN Log";
}
reportextension 50107 "x PxR" extends "PxR" { RDLCLayout = './l/x107.rdlc'; trigger OnPreReport() begin M.Add('XPre'); end; var M: Codeunit "RLN Log"; }

// The cells D to I of the second probe.
report 50113 "NxR,0"
{
    UseRequestPage = false;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    var L: Codeunit "RLN Log";
}
reportextension 50113 "x NxR,0" extends "NxR,0" { RDLCLayout = './l/x113.rdlc'; trigger OnPreReport() begin M.Add('XPre'); end; var M: Codeunit "RLN Log"; }
reportextension 50213 "y NxR,0" extends "NxR,0" { trigger OnPreReport() begin M.Add('YPre'); end; var M: Codeunit "RLN Log"; }
report 50114 "DWNxW"
{
    UseRequestPage = false;
    DefaultLayout = Word;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    var L: Codeunit "RLN Log";
}
reportextension 50114 "x DWNxW" extends "DWNxW" { WordLayout = './l/x114.docx'; trigger OnPreReport() begin M.Add('XPre'); end; var M: Codeunit "RLN Log"; }
report 50115 "DWRxR"
{
    UseRequestPage = false;
    DefaultLayout = Word;
    RDLCLayout = './l/dwrxr.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    var L: Codeunit "RLN Log";
}
reportextension 50115 "x DWRxR" extends "DWRxR" { RDLCLayout = './l/x115.rdlc'; trigger OnPreReport() begin M.Add('XPre'); end; var M: Codeunit "RLN Log"; }
report 50116 "DWRxW"
{
    UseRequestPage = false;
    DefaultLayout = Word;
    RDLCLayout = './l/dwrxw.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    var L: Codeunit "RLN Log";
}
reportextension 50116 "x DWRxW" extends "DWRxW" { WordLayout = './l/x116.docx'; trigger OnPreReport() begin M.Add('XPre'); end; var M: Codeunit "RLN Log"; }
report 50118 "NxSW,R"
{
    UseRequestPage = false;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    var L: Codeunit "RLN Log";
}
reportextension 50118 "x NxSW,R" extends "NxSW,R" { rendering { layout(XW) { Type = Word; LayoutFile = './l/x118.docx'; } } trigger OnPreReport() begin M.Add('XPre'); end; var M: Codeunit "RLN Log"; }
reportextension 50218 "y NxSW,R" extends "NxSW,R" { RDLCLayout = './l/y118.rdlc'; trigger OnPreReport() begin M.Add('YPre'); end; var M: Codeunit "RLN Log"; }

// Quiet extensions: a layout property and nothing else.
report 50119 "NxqR"
{
    UseRequestPage = false;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    var L: Codeunit "RLN Log";
}
reportextension 50119 "x NxqR" extends "NxqR" { RDLCLayout = './l/x119.rdlc'; }
report 50120 "RxqW"
{
    UseRequestPage = false;
    RDLCLayout = './l/rxqw.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    var L: Codeunit "RLN Log";
}
reportextension 50120 "x RxqW" extends "RxqW" { WordLayout = './l/x120.docx'; }

// The base of another app has two layout properties and DefaultLayout = RDLC.
reportextension 50151 "x Two Layouts" extends "RLN Two Layouts"
{
    RDLCLayout = './l/x151.rdlc';
    dataset { modify(Row) { trigger OnAfterAfterGetRecord() begin M.Add('XRow'); end; } }
    trigger OnPreReport() begin M.Add('XPre'); end;
    var M: Codeunit "RLN Log";
}

// No layout property on an extension, and only the first of the two adds to the request page: a save from the request page
// handler runs both.
report 50121 "Rx0,0"
{
    UsageCategory = None;
    RDLCLayout = './l/rx00.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    requestpage { layout { area(Content) { field(Opt; Opt) { ApplicationArea = All; } } } }
    trigger OnPreReport() begin L.Add('Pre' + Format(Opt, 0, 9)); end;
    trigger OnPostReport() begin L.Add('Post'); end;
    var L: Codeunit "RLN Log"; Opt: Integer;
}
reportextension 50121 "x Rx0,0" extends "Rx0,0"
{
    dataset { modify(Row) { trigger OnAfterAfterGetRecord() begin M.Add('XRow'); end; } }
    requestpage { layout { addlast(Content) { field(XOpt; XOpt) { ApplicationArea = All; } } } }
    trigger OnPreReport() begin M.Add('XPre' + Format(XOpt, 0, 9)); end;
    trigger OnPostReport() begin M.Add('XPost'); end;
    var M: Codeunit "RLN Log"; XOpt: Integer;
}
reportextension 50221 "y Rx0,0" extends "Rx0,0"
{
    dataset { modify(Row) { trigger OnAfterAfterGetRecord() begin M.Add('YRow' + Format(Kept, 0, 9)); end; } }
    trigger OnPreReport() begin M.Add('YPre'); end;
    trigger OnPostReport() begin M.Add('YPost'); end;
    procedure Keep(Value: Integer) begin Kept := Value; end;
    var M: Codeunit "RLN Log"; Kept: Integer;
}

// A request page report without a layout; only a quiet extension has one.
report 50122 "NxqR Page"
{
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } } }
    requestpage { layout { area(Content) { field(Opt; Opt) { ApplicationArea = All; } } } }
    var Opt: Integer;
}
reportextension 50122 "x NxqR Page" extends "NxqR Page" { RDLCLayout = './l/x122.rdlc'; }

// One extension without a layout property and with nothing on the request page: it adds a column, a data item and triggers.
report 50123 "Nx0"
{
    UsageCategory = None;
    RDLCLayout = './l/rx00.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = filter(1 .. 2)); column(Number; Number) { } trigger OnAfterGetRecord() begin L.Add('Row'); end; } }
    requestpage { layout { area(Content) { field(Opt; Opt) { ApplicationArea = All; } } } }
    trigger OnPreReport() begin L.Add('Pre' + Format(Opt, 0, 9)); end;
    trigger OnPostReport() begin L.Add('Post'); end;
    var L: Codeunit "RLN Log"; Opt: Integer;
}
reportextension 50123 "x Nx0" extends "Nx0"
{
    dataset
    {
        add(Row) { column(XCol; Row.Number * 10) { } }
        modify(Row) { trigger OnAfterAfterGetRecord() begin M.Add('XRow' + Format(Kept, 0, 9)); end; }
        addlast(Row) { dataitem(Sub; Integer) { DataItemTableView = where(Number = const(7)); column(SubNo; Number) { } trigger OnAfterGetRecord() begin M.Add('XSub'); end; } }
    }
    trigger OnPreReport() begin M.Add('XPre'); end;
    trigger OnPostReport() begin M.Add('XPost'); end;
    procedure Keep(Value: Integer) begin Kept := Value; end;
    var M: Codeunit "RLN Log"; Kept: Integer;
}

// The extension of a report of another app.
reportextension 50150 "x Other" extends "RLN Other App"
{
    RDLCLayout = './l/x150.rdlc';
    WordLayout = './l/x150.docx';
    dataset { add(Row) { column(XCol; Number * 10) { } } modify(Row) { trigger OnAfterAfterGetRecord() begin M.Add('XRow'); end; } }
    trigger OnPreReport() begin M.Add('XPre'); end;
    var M: Codeunit "RLN Log";
}
