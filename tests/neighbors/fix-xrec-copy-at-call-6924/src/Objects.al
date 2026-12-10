// Neighbors of records/write_call_xrec.rs (assumption xrec-copy-at-call): xRec of an Insert(true), Delete(true),
// Modify(true) or Rename is a copy of Rec at the call for table procedures and OnValidate; filters follow Rec on a normal
// record only; Modify in an insert trigger before the write raises the SystemId error only with a stored row's SystemId.
// The act is chosen by the log's Mode; Pos names the trigger that runs it.
table 51750 "NXC Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
        field(3; W; Text[30])
        {
            trigger OnValidate()
            begin
                Log.Add('VW x=' + xRec.V);
            end;
        }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }

    var
        Log: Codeunit "NXC Log";

    trigger OnInsert()
    begin
        case Log.Mode() of
            'trigrecproc':
                begin
                    Rec.V := 'asg';
                    Log.Add('P x=' + Rec.ShowX());
                end;
            'trigvalw':
                begin
                    Rec.V := 'asg';
                    Rec.Validate(W, 'w');
                end;
        end;
        Act('T.I');
    end;

    trigger OnModify()
    begin
        Act('T.M');
    end;

    trigger OnDelete()
    begin
        Act('T.D');
    end;

    trigger OnRename()
    begin
        Act('T.R');
    end;

    procedure ShowX(): Text
    begin
        exit(xRec.V + '|' + xRec.GetFilters());
    end;

    procedure Act(Pos: Text)
    var
        Src: Record "NXC Row";
    begin
        if Log.Pos() <> Pos then
            exit;
        case Log.Mode() of
            'proc':
                Log.Add('P x=' + ShowX());
            'recproc':
                begin
                    Rec.V := 'asg';
                    Log.Add('P x=' + Rec.ShowX());
                end;
            'assignproc':
                begin
                    Rec.V := 'asg';
                    Log.Add('P x=' + ShowX());
                end;
            'assignvalw':
                begin
                    Rec.V := 'asg';
                    Rec.Validate(W, 'w');
                end;
            'setrange':
                Rec.SetRange(V, 'flt');
            'modify':
                Rec.Modify();
            'sck':
                begin
                    Rec.SetCurrentKey(V);
                    Log.Add('P x=' + ShowX());
                end;
            'transferproc':
                begin
                    Src.K := 'SRC';
                    Src.V := 'src';
                    Rec.TransferFields(Src, false);
                    Log.Add('P x=' + ShowX());
                end;
        end;
    end;
}

tableextension 51751 "NXC Row Ext" extends "NXC Row"
{
    trigger OnBeforeInsert()
    begin
        Act('E.BI');
        Log.Add('E.BI x=' + xRec.V + '|' + xRec.GetFilters());
    end;

    trigger OnAfterInsert()
    begin
        Log.Add('E.AI x=' + xRec.V + '|' + xRec.GetFilters());
    end;

    trigger OnAfterRename()
    begin
        Log.Add('E.AR r=' + Rec.GetFilters() + ' x=' + xRec.GetFilters());
    end;

    var
        Log: Codeunit "NXC Log";
}

codeunit 51752 "NXC Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        CurMode: Text;
        CurPos: Text;

    procedure Reset(NewPos: Text; NewMode: Text)
    begin
        Lines := '';
        CurPos := NewPos;
        CurMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurMode);
    end;

    procedure Pos(): Text
    begin
        exit(CurPos);
    end;

    procedure Add(Line: Text)
    begin
        if Lines <> '' then
            Lines += ' ; ';
        Lines += Line;
    end;

    procedure Dump(): Text
    begin
        exit(Lines);
    end;
}

codeunit 51753 "NXC Subs"
{
    var
        Log: Codeunit "NXC Log";

    [EventSubscriber(ObjectType::Table, Database::"NXC Row", 'OnBeforeInsertEvent', '', false, false)]
    local procedure OnBeforeInsertRow(var Rec: Record "NXC Row"; RunTrigger: Boolean)
    begin
        case Log.Mode() of
            'subvalidate':
                Rec.Validate(V, 'subv');
            'subcaption':
                Log.Add('S ' + Rec.FieldCaption(V));
        end;
    end;
}
