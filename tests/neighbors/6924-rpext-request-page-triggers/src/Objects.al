// Neighbors of the triggers on the request pages of run-changing reportextensions (al-runner issue 6924). The pinned shapes
// (reports/extensions/Y64LocalProcNames.al:194-249, W3RpExtRequestPage.al:95-200) and one fact flipped per report: the call
// form, an error on the page, a trigger body that writes a variable or calls a builtin, a codeunit procedure body that is not
// the log append, a base request page trigger body that writes a variable, a quit in OnInitReport, a trigger kind, SaveValues,
// the app of the extension. Report "NRX NoCtl" holds the extension control on a base variable that no base control shows.
table 71100 "NRX Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 71101 "NRX Log"
{
    SingleInstance = true;
    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Notify(Entry: Text)
    begin
        Message(Entry);
    end;

    procedure Put(Entry: Text)
    begin
        Entries := Entry;
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit(Result);
    end;
}

// The Y64 shape: one extension, request page OnOpenPage and modify OnAfterValidate through a request page procedure.
report 71102 "NRX One"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; Opt)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        L.Add('base validate');
                    end;
                }
            }
        }
        trigger OnOpenPage()
        begin
            L.Add('base open');
        end;
    }
    trigger OnPreReport()
    begin
        L.Add('base pre');
    end;
    var
        L: Codeunit "NRX Log";
        Opt: Boolean;
}

reportextension 71103 "NRX One Ext" extends "NRX One"
{
    requestpage
    {
        layout
        {
            modify(F1)
            {
                trigger OnAfterValidate()
                begin
                    P('ext after');
                end;
            }
        }
        trigger OnOpenPage()
        begin
            P('ext open');
        end;

        local procedure P(Where: Text)
        var
            Log: Codeunit "NRX Log";
        begin
            Log.Add(Where);
        end;
    }
    trigger OnPreReport()
    begin
        EL.Add('ext pre note=' + Note);
    end;
    procedure SetNote(N: Text)
    begin
        Note := N;
    end;
    var
        EL: Codeunit "NRX Log";
        Note: Text;
}

// The W3 shape: two extensions with OnOpenPage and OnClosePage reading their own variable.
report 71104 "NRX Two"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage
    {
        layout { area(Content) { group(Main) { field(MainCtl; MainVal) { ApplicationArea = All; } } } }
        trigger OnOpenPage()
        begin
            L.Add('base open');
        end;
        trigger OnClosePage()
        begin
            L.Add('base close');
        end;
    }
    protected var
        MainVal: Integer;
    var
        L: Codeunit "NRX Log";
}

reportextension 71105 "NRX Two Ext1" extends "NRX Two"
{
    requestpage
    {
        layout { addlast(Main) { field(ExtOwn; OwnVal) { ApplicationArea = All; } } }
        trigger OnOpenPage()
        begin
            EL.Add('ext1 open own=' + Format(OwnVal));
        end;
        trigger OnClosePage()
        begin
            EL.Add('ext1 close own=' + Format(OwnVal));
        end;
    }
    var
        OwnVal: Integer;
        EL: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        EL.Add('ext1 pre');
    end;
}

reportextension 71106 "NRX Two Ext2" extends "NRX Two"
{
    requestpage
    {
        trigger OnOpenPage()
        begin
            EL.Add('ext2 open');
        end;
        trigger OnClosePage()
        begin
            EL.Add('ext2 close main=' + Format(MainVal));
        end;
    }
    var
        EL: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        EL.Add('ext2 pre');
    end;
}

// An error raised by the base control's OnValidate while the page is open.
report 71107 "NRX Err"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; Opt)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        Error('boom');
                    end;
                }
            }
        }
    }
    var
        Opt: Boolean;
}

reportextension 71108 "NRX Err Ext" extends "NRX Err"
{
    requestpage
    {
        trigger OnOpenPage()
        begin
            EL.Add('ext open');
        end;
    }
    var
        EL: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        EL.Add('ext pre');
    end;
}

// The extension's OnOpenPage writes its own variable that OnPreReport reads.
report 71109 "NRX Writes"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage { layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } } }
    var
        Opt: Boolean;
}

reportextension 71110 "NRX Writes Ext" extends "NRX Writes"
{
    requestpage
    {
        trigger OnOpenPage()
        begin
            Flag := true;
        end;
    }
    var
        Flag: Boolean;
        EL: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        EL.Add('ext pre flag=' + Format(Flag));
    end;
}

// OnValidate on a control the extension adds, bound to its own variable.
report 71111 "NRX AddedValidate"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage { layout { area(Content) { group(G) { field(F1; Opt) { ApplicationArea = All; } } } } }
    var
        Opt: Boolean;
}

reportextension 71112 "NRX AddedValidate Ext" extends "NRX AddedValidate"
{
    requestpage
    {
        layout
        {
            addlast(G)
            {
                field(ExtCtl; Own)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        EL.Add('ext validate');
                    end;
                }
            }
        }
    }
    var
        Own: Integer;
        EL: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        EL.Add('ext pre own=' + Format(Own));
    end;
}

// OnQueryClosePage on the extension's request page.
report 71113 "NRX QueryClose"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage { layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } } }
    var
        Opt: Boolean;
}

reportextension 71114 "NRX QueryClose Ext" extends "NRX QueryClose"
{
    requestpage
    {
        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            EL.Add('ext query close');
            exit(true);
        end;
    }
    var
        EL: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        EL.Add('ext pre');
    end;
}

// The report's request page states SaveValues.
report 71115 "NRX Saved"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
    }
    var
        Opt: Boolean;
}

reportextension 71116 "NRX Saved Ext" extends "NRX Saved"
{
    requestpage
    {
        trigger OnOpenPage()
        begin
            EL.Add('ext open');
        end;
    }
    var
        EL: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        EL.Add('ext pre');
    end;
}

// The extension's OnOpenPage calls a builtin other than Format.
report 71117 "NRX Builtin"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage { layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } } }
    var
        Opt: Boolean;
}

reportextension 71118 "NRX Builtin Ext" extends "NRX Builtin"
{
    requestpage
    {
        trigger OnOpenPage()
        begin
            EL.Add(UpperCase('ext open'));
        end;
    }
    var
        EL: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        EL.Add('ext pre');
    end;
}

// The extension is of another app than the report.
reportextension 71119 "NRX Dep Ext" extends "NRX Dep Base"
{
    requestpage
    {
        trigger OnOpenPage()
        begin
            EL.Add('ext open');
        end;
    }
    var
        EL: Codeunit "NRX Dep Log";
    trigger OnPreReport()
    begin
        EL.Add('ext pre');
    end;
}

// An extension control on a base variable that no control of the base shows; no request page trigger.
report 71120 "NRX NoCtl"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage { layout { area(Content) { group(G) { field(BaseCtl; BaseVal) { ApplicationArea = All; } } } } }
    protected var
        BaseVal: Integer;
        NoCtlVal: Integer;
    var
        L: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        L.Add('base pre noctl=' + Format(NoCtlVal) + ' base=' + Format(BaseVal));
    end;
}

reportextension 71121 "NRX NoCtl Ext" extends "NRX NoCtl"
{
    requestpage
    {
        layout
        {
            addlast(G)
            {
                field(ExtNoCtl; NoCtlVal) { ApplicationArea = All; }
                field(ExtBase; BaseVal) { ApplicationArea = All; }
            }
        }
    }
    var
        EL: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        EL.Add('ext pre');
    end;
}

// A trigger on the extension's request page calls a procedure of a SingleInstance codeunit whose body is not the log append
// of the pins: Message.
report 71122 "NRX CuMessage"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage { layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } } }
    var
        Opt: Boolean;
}

reportextension 71123 "NRX CuMessage Ext" extends "NRX CuMessage"
{
    requestpage
    {
        trigger OnOpenPage()
        begin
            EL.Notify('ext open');
        end;
    }
    var
        EL: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        EL.Add('ext pre');
    end;
}

// The same through a request page procedure and a local codeunit variable, with a body that overwrites the log.
report 71124 "NRX CuPut"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage { layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } } }
    var
        Opt: Boolean;
}

reportextension 71125 "NRX CuPut Ext" extends "NRX CuPut"
{
    requestpage
    {
        trigger OnOpenPage()
        begin
            P('ext open');
        end;

        local procedure P(Where: Text)
        var
            Log: Codeunit "NRX Log";
        begin
            Log.Put(Where);
        end;
    }
    var
        EL: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        EL.Add('ext pre');
    end;
}

// The report's request page OnOpenPage writes a variable of the report that the extension's OnPreReport reads.
report 71126 "NRX BaseWrites"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage
    {
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
        trigger OnOpenPage()
        begin
            MainVal := 5;
        end;
    }
    protected var
        MainVal: Integer;
    var
        Opt: Boolean;
}

reportextension 71127 "NRX BaseWrites Ext" extends "NRX BaseWrites"
{
    requestpage
    {
        trigger OnOpenPage()
        begin
            EL.Add('ext open');
        end;
    }
    var
        EL: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        EL.Add('ext pre main=' + Format(MainVal));
    end;
}

// The report's request page OnOpenPage calls a procedure of the report that writes a variable the run reads.
report 71128 "NRX BaseProc"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage
    {
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
        trigger OnOpenPage()
        begin
            SetMain();
        end;
    }
    trigger OnPreReport()
    begin
        L.Add('base pre main=' + Format(MainVal));
    end;
    local procedure SetMain()
    begin
        MainVal := 7;
    end;
    var
        L: Codeunit "NRX Log";
        MainVal: Integer;
        Opt: Boolean;
}

reportextension 71129 "NRX BaseProc Ext" extends "NRX BaseProc"
{
    requestpage
    {
        trigger OnOpenPage()
        begin
            EL.Add('ext open');
        end;
    }
    var
        EL: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        EL.Add('ext pre');
    end;
}

// OnInitReport quits: a call on a report variable opens no request page.
report 71130 "NRX Quit"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Row") { } }
    requestpage
    {
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
        trigger OnOpenPage()
        begin
            L.Add('base open');
        end;
    }
    trigger OnInitReport()
    begin
        L.Add('base init');
        CurrReport.Quit();
    end;
    var
        L: Codeunit "NRX Log";
        Opt: Boolean;
}

reportextension 71131 "NRX Quit Ext" extends "NRX Quit"
{
    requestpage
    {
        trigger OnOpenPage()
        begin
            EL.Add('ext open');
        end;
    }
    var
        EL: Codeunit "NRX Log";
    trigger OnPreReport()
    begin
        EL.Add('ext pre');
    end;
}
