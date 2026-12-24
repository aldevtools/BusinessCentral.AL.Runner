// Neighbors of the triggers on the request page of a run-changing reportextension (al-runner issue 10580): the extension in
// another app than the base report, the call forms, a body that writes a variable, trigger kinds no corpus case measures,
// SaveValues, and extensions of two apps on one request page.
table 72100 "N10580 Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 72101 "N10580 Log"
{
    SingleInstance = true;
    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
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

// The cross-app shape: the extension is of this app, the base report of the dependency app.
reportextension 72102 "N10580 Cross Ext" extends "N10580 Dep Base"
{
    requestpage
    {
        layout { modify(F1) { trigger OnAfterValidate() var L: Codeunit "N10580 Dep Log"; begin L.Add('ext after'); end; } }
        trigger OnOpenPage()
        var
            L: Codeunit "N10580 Dep Log";
        begin
            Flag := true;
            L.Add('ext open note=' + Note + ' flag=' + Format(Flag));
        end;
        trigger OnClosePage()
        var
            L: Codeunit "N10580 Dep Log";
        begin
            L.Add('ext close note=' + Note);
        end;
    }
    trigger OnPreReport()
    var
        L: Codeunit "N10580 Dep Log";
    begin
        L.Add('ext pre note=' + Note);
    end;

    procedure SetNote(N: Text)
    begin
        Note := N;
    end;

    var
        Note: Text;
        Flag: Boolean;
}

// Extensions of two apps on one request page: this app's depends on the other, its id is the higher.
reportextension 72103 "N10580 Ext Of Two" extends "N10580 Dep Base Two"
{
    requestpage
    {
        trigger OnOpenPage()
        var
            L: Codeunit "N10580 Dep Log";
        begin
            L.Add('ext of two open');
        end;
    }
    trigger OnPreReport()
    var
        L: Codeunit "N10580 Dep Log";
    begin
        L.Add('ext of two pre');
    end;
}

// One app: base and extension here.
report 72104 "N10580 Same"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
        trigger OnOpenPage()
        begin
            L.Add('base open');
        end;
        trigger OnClosePage()
        begin
            L.Add('base close');
        end;
    }
    trigger OnPreReport()
    begin
        L.Add('base pre');
    end;
    var
        L: Codeunit "N10580 Log";
        Opt: Boolean;
}

reportextension 72105 "N10580 Same Ext" extends "N10580 Same"
{
    requestpage
    {
        trigger OnOpenPage()
        begin
            Flag := true;
            L.Add('ext open note=' + UpperCase(Note) + ' flag=' + Format(Flag));
        end;
        trigger OnClosePage()
        begin
            Note := 'closed';
            L.Add('ext close');
        end;
    }
    trigger OnPreReport()
    begin
        L.Add('ext pre note=' + Note);
    end;

    procedure SetNote(N: Text)
    begin
        Note := N;
    end;

    var
        L: Codeunit "N10580 Log";
        Note: Text;
        Flag: Boolean;
}

// A trigger kind no corpus case measures on an extension's request page.
report 72106 "N10580 Kind"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage { layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } } }
    var
        Opt: Boolean;
}

reportextension 72107 "N10580 Kind Ext" extends "N10580 Kind"
{
    requestpage
    {
        trigger OnAfterGetCurrRecord()
        begin
        end;
    }
    trigger OnPreReport()
    begin
    end;
}

// SaveValues on the base request page.
report 72108 "N10580 Saved"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
    }
    var
        Opt: Boolean;
}

reportextension 72109 "N10580 Saved Ext" extends "N10580 Saved"
{
    requestpage
    {
        trigger OnOpenPage()
        begin
        end;
    }
    trigger OnPreReport()
    begin
    end;
}

// The partner's shape: field triggers and OnOpenPage/OnClosePage on an extension of a report of another app, a subscriber of
// this app that calls an extension procedure on the report variable it gets by var.
reportextension 72111 "N10580 Dep Ext Partner" extends "N10580 Dep Base Partner"
{
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(PF; PartnerField) { ApplicationArea = All; trigger OnValidate() var L: Codeunit "N10580 Dep Log"; begin L.Add('partner field validate'); end; }
            }
            modify(F1) { trigger OnBeforeValidate() var L: Codeunit "N10580 Dep Log"; begin L.Add('partner before'); end; }
        }
        trigger OnOpenPage()
        var
            L: Codeunit "N10580 Dep Log";
        begin
            L.Add('partner open ' + PartnerNote);
        end;
        trigger OnClosePage()
        var
            L: Codeunit "N10580 Dep Log";
        begin
            L.Add('partner close');
        end;
    }

    procedure SetPartnerNote(N: Text)
    begin
        PartnerNote := N;
    end;

    var
        PartnerNote: Text;
        PartnerField: Boolean;
}

codeunit 72112 "N10580 Partner Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"N10580 Dep Publisher", 'OnBeforeRun', '', false, false)]
    local procedure SetNote(var Rep: Report "N10580 Dep Base Partner")
    begin
        Rep.SetPartnerNote('from subscriber');
    end;
}

reportextension 72114 "N10580 Dep Three Ext Main" extends "N10580 Dep Base Three"
{
    requestpage
    {
        trigger OnOpenPage()
        var
            L: Codeunit "N10580 Dep Log";
        begin
            L.Add('ext three main open');
        end;
    }
    trigger OnPreReport()
    var
        L: Codeunit "N10580 Dep Log";
    begin
        L.Add('ext three main pre');
    end;
}
