// Rows R1 to R5, Flag on R2 and R4. A set stands on the rows of Flag, or on a Time that no row has (a form without a cell).
table 97960 "G1S Row"
{
    DataCaptionFields = Name;
    fields { field(1; Id; Code[10]) { } field(2; Name; Text[30]) { } field(3; Flag; Boolean) { } field(4; Tm; Time) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 97961 "G1S Host"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; RowId; Code[10]) { TableRelation = "G1S Row"; }
        field(3; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("G1S Row"); }
        field(4; Any; Boolean) { FieldClass = FlowField; CalcFormula = exist("G1S Row" where(Id = field(RowId))); }
        field(5; Nm; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("G1S Row".Name where(Id = field(RowId))); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

query 97960 "G1S Query"
{
    elements { dataitem(Rows; "G1S Row") { column(Id; Id) { } } }
}

report 97960 "G1S Report"
{
    ProcessingOnly = true; UseRequestPage = false;
    dataset { dataitem(Rows; "G1S Row") { trigger OnAfterGetRecord() var S: Codeunit "G1S State"; begin S.Row(Rows.Id); end; } }
}

page 97960 "G1S List"
{
    PageType = List; SourceTable = "G1S Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }
}

page 97961 "G1S Host List"
{
    Caption = 'Hosts'; PageType = List; SourceTable = "G1S Host"; DataCaptionFields = RowId; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }
}

page 97962 "G1S Entry"
{
    PageType = Card; UsageCategory = None;
    layout { area(Content) { field(Entry; Entry) { ApplicationArea = All; TableRelation = "G1S Row"; } } }
    var Entry: Code[10];
}

codeunit 97960 "G1S State"
{
    SingleInstance = true;
    var
        Holder: Record "G1S Row";
        Seen: Text;

    procedure Row(Id: Text) begin Seen += Id.Substring(2); end;

    procedure Acts(List: Text)
    var Part: Text;
    begin
        foreach Part in List.Split(',') do Act(Part);
    end;

    local procedure Act(Part: Text)
    var Reader: Record "G1S Row";
    begin
        Holder.FilterGroup(1);
        case Part of
            'flag': begin Holder.SetRange(Tm); Holder.SetRange(Flag, true); end;
            'late': begin Holder.SetRange(Flag); Holder.SetRange(Tm, 010000T); end;
            'none': begin Holder.SetRange(Flag); Holder.SetRange(Tm); end;
            // The call main refuses: another variable of the table reads under the set.
            'count': if Reader.Count() <> 2 then Error('count');
        end;
        Holder.FilterGroup(0);
    end;

    local procedure Data()
    var R: Record "G1S Row"; H: Record "G1S Host"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := 'R' + Format(I); R.Name := 'Name' + Format(I); R.Flag := I mod 2 = 0; if R.Insert() then;
        end;
        H.Id := 1; H.RowId := 'R1'; if H.Insert() then;
        Commit();
    end;

    procedure Reads(Before: Text; What: Text; After: Text; Expected: Text)
    var Got: Text;
    begin
        Data();
        Acts(Before);
        Got := Read(What);
        Acts(After);
        if Got <> Expected then Error('read "%1"', Got);
    end;

    local procedure Read(What: Text): Text
    var
        H: Record "G1S Host"; Q: Query "G1S Query"; ListP: TestPage "G1S List"; HostP: TestPage "G1S Host List"; EntryP: TestPage "G1S Entry";
    begin
        Seen := '';
        H.Get(1);
        case What of
            'flow-count': begin H.CalcFields(Cnt); exit(Format(H.Cnt)); end;
            'flow-exist': begin H.CalcFields(Any); exit(Format(H.Any, 0, 9)); end;
            'flow-lookup': begin H.CalcFields(Nm); exit(H.Nm); end;
            'flow-auto': begin H.SetAutoCalcFields(Cnt); H.FindFirst(); exit(Format(H.Cnt)); end;
            'flow-filter': begin H.SetRange(Cnt, 5); exit(Format(H.Count())); end;
            'relation': begin H.Validate(RowId, 'R1'); exit(H.RowId); end;
            'caption': begin H.SetRange(RowId, 'R1'); HostP.Trap(); Page.Run(Page::"G1S Host List", H); exit(HostP.Caption()); end;
            'entry': begin EntryP.OpenEdit(); EntryP.Entry.SetValue('R'); exit(EntryP.Entry.Value()); end;
            'query': begin Q.Open(); while Q.Read() do Row(Q.Id); Q.Close(); end;
            'report': Report.Run(Report::"G1S Report", false);
            'page': begin ListP.OpenView(); if ListP.First() then repeat Row(ListP.Id.Value()); until not ListP.Next(); ListP.Close(); end;
        end;
        exit(Seen);
    end;
}
