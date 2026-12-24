table 50100 "XNT Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; K; Code[20]) { }
        field(2; Val; Text[30])
        {
            trigger OnValidate()
            var
                Log: Codeunit "XNT Log";
            begin
                Log.Add('V.Val', Rec, xRec);
            end;
        }
        field(3; Qty; Integer)
        {
            Caption = 'Quantity Caption';
            trigger OnValidate()
            var
                N: Record "XNT Row";
                Setup: Codeunit "XNT Setup";
                Log: Codeunit "XNT Log";
                Nest: Codeunit "XNT Nest";
                Temp: Record "XNT Row" temporary;
                Arr: array[2] of Record "XNT Row";
            begin
                if not Setup.Hosting() then
                    exit;
                Log.Add('FV', Rec, xRec);
                if Setup.Take('DIR') then begin
                    N.Init();
                    N.K := 'NEW';
                    N.Val := 'buf';
                    N.Insert(true);
                end;
                if Setup.Take('CU') then
                    Nest.InsertNew();
                if Setup.Take('TAB') then
                    TabInsert();
                if Setup.Take('TABREC') then
                    Rec.TabInsert();
                if Setup.Take('OWN') then
                    Rec.Insert(true);
                if Setup.Take('XREC') then begin
                    xRec.K := 'NEW';
                    xRec.Insert(true);
                end;
                if Setup.Take('TEMP') then begin
                    Temp.K := 'NEW';
                    Temp.Insert(true);
                end;
                if Setup.Take('ARR') then begin
                    Arr[1].K := 'NEW';
                    Arr[1].Insert(true);
                end;
                if Setup.Take('TRY') then
                    if TryInsert() then;
                if Setup.Take('DEL') then begin
                    N.K := 'DEL';
                    N.Insert();
                    N.Delete(true);
                end;
                OnValidateQty(Rec, xRec);
                Log.Add('FV after', Rec, xRec);
            end;
        }
    }
    keys { key(PK; K) { Clustered = true; } }

    trigger OnInsert()
    var
        Log: Codeunit "XNT Log";
    begin
        Log.Add('T', Rec, xRec);
        if Qty <> 0 then begin
            OnInsertCheck(Rec, xRec);
            Log.Add('T after', Rec, xRec);
        end;
    end;

    trigger OnModify()
    var
        Log: Codeunit "XNT Log";
    begin
        Log.Add('M', Rec, xRec);
        OnInsertCheck(Rec, xRec);
        Log.Add('M after', Rec, xRec);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "XNT Log";
    begin
        Log.Add('D', Rec, xRec);
        OnInsertCheck(Rec, xRec);
        Log.Add('D after', Rec, xRec);
    end;

    [TryFunction]
    local procedure TryInsert()
    var
        N: Record "XNT Row";
    begin
        N.K := 'NEW';
        N.Insert(true);
    end;

    procedure TabInsert()
    var
        N: Record "XNT Row";
    begin
        N.Init();
        N.K := 'NEW';
        N.Val := 'buf';
        N.Insert(true);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnInsertCheck(var Row: Record "XNT Row"; xRow: Record "XNT Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnValidateQty(var Row: Record "XNT Row"; xRow: Record "XNT Row")
    begin
    end;
}

tableextension 50101 "XNT Row Ext" extends "XNT Row"
{
    fields
    {
        field(50100; XQty; Integer)
        {
            DataClassification = SystemMetadata;
            trigger OnValidate()
            var
                N: Record "XNT Row";
                Setup: Codeunit "XNT Setup";
                Log: Codeunit "XNT Log";
            begin
                Log.Add('XFV', Rec, xRec);
                if Setup.Take('XFV') then begin
                    N.Init();
                    N.K := 'NEW';
                    N.Val := 'buf';
                    N.Insert(true);
                end;
                Log.Add('XFV after', Rec, xRec);
            end;
        }
        modify(Qty)
        {
            trigger OnBeforeValidate()
            var
                N: Record "XNT Row";
                Setup: Codeunit "XNT Setup";
                Log: Codeunit "XNT Log";
            begin
                if Setup.Take('XBV') then begin
                    Log.Add('XBV', Rec, xRec);
                    N.Init();
                    N.K := 'NEW';
                    N.Val := 'buf';
                    N.Insert(true);
                    Log.Add('XBV after', Rec, xRec);
                end;
            end;

            trigger OnAfterValidate()
            var
                N: Record "XNT Row";
                Setup: Codeunit "XNT Setup";
                Log: Codeunit "XNT Log";
            begin
                if Setup.Take('XAV') then begin
                    Log.Add('XAV', Rec, xRec);
                    N.Init();
                    N.K := 'NEW';
                    N.Val := 'buf';
                    N.Insert(true);
                    Log.Add('XAV after', Rec, xRec);
                end;
            end;
        }
    }

    trigger OnBeforeDelete()
    var
        Log: Codeunit "XNT Log";
    begin
        Log.Add('EBD', Rec, xRec);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "XNT Log";
    begin
        Log.Add('ED', Rec, xRec);
    end;

    trigger OnBeforeInsert()
    var
        Log: Codeunit "XNT Log";
    begin
        Log.Add('EB', Rec, xRec);
    end;

    trigger OnInsert()
    var
        Log: Codeunit "XNT Log";
        Setup: Codeunit "XNT Setup";
    begin
        Log.Add('E', Rec, xRec);
        if Setup.ValidateInExt() then
            Rec.Validate(Val);
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "XNT Log";
    begin
        Log.Add('EA', Rec, xRec);
    end;

    procedure ExtInsert()
    var
        N: Record "XNT Row";
    begin
        N.Init();
        N.K := 'NEW';
        N.Val := 'buf';
        N.Insert(true);
    end;

    procedure ExtChain()
    var
        Chain: Codeunit "XNT Chain";
    begin
        Chain.Step(Rec);
    end;
}

table 50102 "XNT Other"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; K; Code[20]) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    procedure MakeRow()
    var
        Nest: Codeunit "XNT Nest";
    begin
        Nest.InsertNew();
    end;
}

codeunit 50103 "XNT Log"
{
    SingleInstance = true;

    var
        Lines: Text;

    procedure Reset()
    begin
        Lines := '';
    end;

    procedure Add(Where: Text; R: Record "XNT Row"; X: Record "XNT Row")
    begin
        Lines += StrSubstNo('%1 R=%2/%3/%4 X=%5/%6/%7;', Where, R.K, R.Val, R.Qty, X.K, X.Val, X.Qty);
    end;

    procedure Note(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Dump(): Text
    begin
        exit(Lines);
    end;
}

codeunit 50104 "XNT Setup"
{
    SingleInstance = true;

    var
        Host: Text;
        Touch: Integer;
        InExt: Boolean;

    procedure Reset()
    begin
        Host := '';
        Touch := 0;
        InExt := false;
    end;

    procedure Arm(NewHost: Text)
    begin
        Host := NewHost;
    end;

    procedure Hosting(): Boolean
    begin
        exit(Host <> '');
    end;

    procedure Take(Where: Text): Boolean
    begin
        if Host <> Where then
            exit(false);
        Host := '-';
        exit(true);
    end;

    procedure SetTouch(NewTouch: Integer; NewInExt: Boolean)
    begin
        Touch := NewTouch;
        InExt := NewInExt;
    end;

    procedure TouchMode(): Integer
    begin
        exit(Touch);
    end;

    procedure ValidateInExt(): Boolean
    begin
        exit(InExt);
    end;
}

codeunit 50105 "XNT Nest"
{
    procedure InsertNew()
    var
        N: Record "XNT Row";
    begin
        N.Init();
        N.K := 'NEW';
        N.Val := 'buf';
        N.Insert(true);
    end;
}

codeunit 50106 "XNT Chain"
{
    procedure Step(var Row: Record "XNT Row")
    var
        Other: Record "XNT Other";
    begin
        Other.MakeRow();
    end;
}

codeunit 50107 "XNT Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"XNT Row", 'OnInsertCheck', '', false, false)]
    local procedure OnInsertCheck(var Row: Record "XNT Row"; xRow: Record "XNT Row")
    var
        Setup: Codeunit "XNT Setup";
        Log: Codeunit "XNT Log";
        RecId: RecordId;
    begin
        case Setup.TouchMode() of
            1:
                Log.Note('S FieldNo=' + Format(Row.FieldNo(Qty)));
            2:
                Log.Note('S FieldName=' + Row.FieldName(Qty));
            3:
                Log.Note('S FieldCaption=' + Row.FieldCaption(Qty));
            4:
                Log.Note('S TableCaption=' + Row.TableCaption());
            5:
                Log.Note('S TableName=' + Row.TableName());
            6:
                Log.Note('S IsTemporary=' + Format(Row.IsTemporary()));
            7:
                begin
                    RecId := Row.RecordId();
                    Log.Note('S RecordId=' + Format(RecId));
                end;
            8:
                Log.Note('S HasFilter=' + Format(Row.HasFilter()));
            9:
                Log.Note('S GetPosition=' + Row.GetPosition(false));
            10:
                Row.Mark(true);
            11:
                Row.SetRecFilter();
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XNT Row", 'OnValidateQty', '', false, false)]
    local procedure OnValidateQty(var Row: Record "XNT Row"; xRow: Record "XNT Row")
    var
        N: Record "XNT Row";
        Setup: Codeunit "XNT Setup";
    begin
        if Setup.Take('SUB') then begin
            N.Init();
            N.K := 'NEW';
            N.Val := 'buf';
            N.Insert(true);
        end;
        if Setup.Take('CHAIN') then
            Row.ExtChain();
        if Setup.Take('EXT') then
            Row.ExtInsert();
    end;
}
