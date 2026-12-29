codeunit 50190 "K Log"
{
    SingleInstance = true;
    var T: Text; Site: Integer; Kind: Integer;
    procedure Add(S: Text) begin T += S + ';'; end;
    procedure Take() R: Text begin R := T; T := ''; end;
    procedure Set(S: Integer; K: Integer) begin Site := S; Kind := K; end;
    procedure At(S: Integer): Integer begin if S = Site then exit(Kind); end;
}
table 50100 "K Row"
{
    fields { field(1; "No."; Code[20]) {} field(2; Batch; Integer) { }
        field(3; Note; Text[30]) { trigger OnValidate() begin Probe(2); end; }
        field(5; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("K Row" where(Batch = field(Batch))); } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() begin L.Add('OnInsert ' + "No."); end;
    trigger OnModify() begin L.Add('OnModify ' + "No." + '/' + xRec."No."); Probe(6); end;
    trigger OnRename() begin L.Add('OnRename ' + "No." + '/' + xRec."No."); end;
    trigger OnDelete() begin L.Add('OnDelete ' + "No."); end;
    var L: Codeunit "K Log";
    local procedure Probe(S: Integer) var R2: Record "K Row"; RR: RecordRef; begin
        case L.At(S) of
            1: begin L.Add(Format(Rec.LoadFields(Note)) + Rec.Note); end;
            2: begin L.Add(Format(Rec.Insert())); end;
        end; end;
}
page 50100 "K Rows"
{
    PageType = List; SourceTable = "K Row"; DelayedInsert = true;
    layout { area(Content) {
        field(BatchCtl; BatchFilter) { trigger OnValidate() begin FilterRows(); CurrPage.Update(false); end; }
        field(FiltCtl; BatchFilter) { trigger OnValidate() begin FilterRows(); Probe(4); end; }
        field(ViewCtl; Plain) { trigger OnValidate() begin Rec.SetRange(Note); Rec.SetFilter("No.", 'B*'); end; }
        field(ProbeCtl; Plain) { trigger OnValidate() begin Probe(3); end; }
        repeater(Lines) { field(NoCtl; Rec."No.") { trigger OnValidate() begin Probe(7); end; } field(RowBatchCtl; Rec.Batch) { } field(NoteCtl; Rec.Note) { trigger OnValidate() begin Probe(1); end; } }
    } }
    actions { area(Processing) { action(Act) { trigger OnAction() begin Probe(5); end; } } }
    trigger OnOpenPage() begin FilterRows(); end;
    trigger OnAfterGetCurrRecord() begin L.Add('C' + Rec."No." + '/' + xRec."No."); Probe(8); end;
    trigger OnAfterGetRecord() begin L.Add('R' + Rec."No."); end;
    trigger OnNewRecord(BelowxRec: Boolean) begin L.Add('N' + xRec."No."); end;
    trigger OnModifyRecord(): Boolean begin L.Add('PM' + Rec."No." + '/' + xRec."No."); Probe(9); end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin L.Add('PI' + Rec."No." + '/' + xRec."No."); end;
    trigger OnDeleteRecord(): Boolean begin L.Add('PD' + Rec."No."); end;
    trigger OnQueryClosePage(A: Action): Boolean begin L.Add('Q' + Rec."No." + '/' + xRec."No."); exit(true); end;
    var L: Codeunit "K Log"; BatchFilter: Integer; Plain: Integer;
    local procedure FilterRows() begin Rec.FilterGroup(2); Rec.SetRange(Batch, BatchFilter); Rec.FilterGroup(0); end;
    local procedure Probe(S: Integer) var R2: Record "K Row"; RR: RecordRef; begin
        case L.At(S) of
            1: begin L.Add(Format(Rec.LoadFields(Note)) + Rec.Note); end;
            2: begin L.Add(Format(Rec.Insert())); end;
        end; end;
}
