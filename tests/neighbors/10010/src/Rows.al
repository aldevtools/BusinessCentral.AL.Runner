// BC Documentation: Error method; TestPage field SetValue
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/dialog/dialog-error-string-joker-method
// Scope: in-scope
// BC versions: 27.5, 28.5, 29.0
// local object: own tables, table extension, pages and subscribers in this file
// Fixtures used: Probe Observer.
// Probe: written against observed behavior of BC 28.5.
// Facts: the SetValue ends quietly after Error('') from table code (the field's OnValidate, a validate event subscriber, a
//   table extension's trigger or field, Rec.Validate inside a control trigger) on a stored row and after New(), with and
//   without a key, also on a temporary source table. The field keeps its value, writes made before the Error('') stay, and
//   Rec changes made by the trigger are undone.

table 81892 "EEW Tog"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Note; Text[30]) { }
        field(10; DirectOwn; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Error('');
            end;
        }
        field(11; DirectPlain; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Error('');
            end;
        }
        field(12; AskOwn; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                if not Confirm('Sure?') then
                    Error('');
            end;
        }
        field(13; AskPlain; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                if not Confirm('Sure?') then
                    Error('');
            end;
        }
        field(14; WrOwn; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Db.Init();
                Db."Code" := 'NEW';
                Db.Insert();
                Db.Get('S');
                Db.Note := 'touched';
                Db.Modify();
                Error('');
            end;
        }
        field(15; WrPlain; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Db.Init();
                Db."Code" := 'NEW';
                Db.Insert();
                Db.Get('S');
                Db.Note := 'touched';
                Db.Modify();
                Error('');
            end;
        }
        field(16; WrCOwn; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Db.Init();
                Db."Code" := 'NEW';
                Db.Insert();
                Db.Get('S');
                Db.Note := 'touched';
                Db.Modify();
                Commit();
                Error('');
            end;
        }
        field(17; WrCPlain; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Db.Init();
                Db."Code" := 'NEW';
                Db.Insert();
                Db.Get('S');
                Db.Note := 'touched';
                Db.Modify();
                Commit();
                Error('');
            end;
        }
        field(18; RecWOwn; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Rec.Note := 'changed';
                Error('');
            end;
        }
        field(19; RecWPlain; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Rec.Note := 'changed';
                Error('');
            end;
        }
        field(20; SelfModOwn; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Rec.Note := 'changed';
                if Rec.Modify() then
                    Log.Add('modified');
                Error('');
            end;
        }
        field(21; SelfModPlain; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Rec.Note := 'changed';
                if Rec.Modify() then
                    Log.Add('modified');
                Error('');
            end;
        }
        field(22; BoomOwn; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Db.Init();
                Db."Code" := 'NEW';
                Db.Insert();
                Db.Get('S');
                Db.Note := 'touched';
                Db.Modify();
                Error('boom');
            end;
        }
        field(23; BoomPlain; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Db.Init();
                Db."Code" := 'NEW';
                Db.Insert();
                Db.Get('S');
                Db.Note := 'touched';
                Db.Modify();
                Error('boom');
            end;
        }
        field(24; TxtOwn; Text[30])
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Error('');
            end;
        }
        field(25; TxtPlain; Text[30])
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Error('');
            end;
        }
        field(26; CodOwn; Code[20])
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Error('');
            end;
        }
        field(27; CodPlain; Code[20])
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Error('');
            end;
        }
        field(28; NumOwn; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Error('');
            end;
        }
        field(29; NumPlain; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Error('');
            end;
        }
        field(30; DecOwn; Decimal)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Error('');
            end;
        }
        field(31; DecPlain; Decimal)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Error('');
            end;
        }
        field(32; DteOwn; Date)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Error('');
            end;
        }
        field(33; DtePlain; Date)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Error('');
            end;
        }
        field(34; SubBeforeOwn; Boolean)
        {
        }
        field(35; SubBeforePlain; Boolean)
        {
        }
        field(36; SubAfterOwn; Boolean)
        {
        }
        field(37; SubAfterPlain; Boolean)
        {
        }
        field(38; TeBeforeOwn; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
            end;
        }
        field(39; TeBeforePlain; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
            end;
        }
        field(40; TeAfterOwn; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
            end;
        }
        field(41; TeAfterPlain; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
            end;
        }
        field(42; ViaOwn; Boolean)
        {
        }
        field(43; InnerPlain; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
                Db: Record "EEW Db";
            begin
                Log.Add('table');
                Error('');
            end;
        }
    }
    keys { key(PK; "Code") { Clustered = true; } }

    procedure YN(B: Boolean): Text
    begin
        if B then
            exit('Y');
        exit('n');
    end;

    procedure Describe(): Text
    begin
        exit("Code" + '/' + Note + '/' + YN(DirectOwn) + YN(DirectPlain) + YN(AskOwn) + YN(AskPlain) + YN(WrOwn) + YN(WrPlain) + YN(WrCOwn) + YN(WrCPlain) + YN(RecWOwn) + YN(RecWPlain) + YN(SelfModOwn) + YN(SelfModPlain) + YN(BoomOwn) + YN(BoomPlain) + YN(SubBeforeOwn) + YN(SubBeforePlain) + YN(SubAfterOwn) + YN(SubAfterPlain) + YN(TeBeforeOwn) + YN(TeBeforePlain) + YN(TeAfterOwn) + YN(TeAfterPlain) + YN(ViaOwn) + YN(InnerPlain) + '/' + Format(TxtOwn) + '|' + Format(TxtPlain) + '|' + Format(CodOwn) + '|' + Format(CodPlain) + '|' + Format(NumOwn) + '|' + Format(NumPlain) + '|' + Format(DecOwn) + '|' + Format(DecPlain) + '|' + Format(DteOwn) + '|' + Format(DtePlain));
    end;
}

tableextension 81892 "EEW Tog Ext" extends "EEW Tog"
{
    fields
    {
        modify(TeBeforeOwn)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "EEW Log";
            begin
                Log.Add('ext');
                Error('');
            end;
        }
        modify(TeBeforePlain)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "EEW Log";
            begin
                Log.Add('ext');
                Error('');
            end;
        }
        modify(TeAfterOwn)
        {
            trigger OnAfterValidate()
            var
                Log: Codeunit "EEW Log";
            begin
                Log.Add('ext');
                Error('');
            end;
        }
        modify(TeAfterPlain)
        {
            trigger OnAfterValidate()
            var
                Log: Codeunit "EEW Log";
            begin
                Log.Add('ext');
                Error('');
            end;
        }
        field(90; TeFieldOwn; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
            begin
                Log.Add('ext');
                Error('');
            end;
        }
        field(91; TeFieldPlain; Boolean)
        {
            trigger OnValidate()
            var
                Log: Codeunit "EEW Log";
            begin
                Log.Add('ext');
                Error('');
            end;
        }
    }
}

table 81893 "EEW Head"
{
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 81894 "EEW Db"
{
    fields { field(1; "Code"; Code[20]) { } field(2; Note; Text[30]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 81893 "EEW Log"
{
    SingleInstance = true;

    var
        Txt: Text;

    procedure Add(S: Text)
    begin
        Txt += S + ';';
    end;

    procedure Take() R: Text
    begin
        R := Txt;
        Txt := '';
    end;
}

codeunit 81894 "EEW Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"EEW Tog", 'OnBeforeValidateEvent', 'SubBeforeOwn', false, false)]
    local procedure SubSubBeforeOwn(var Rec: Record "EEW Tog")
    var
        Log: Codeunit "EEW Log";
    begin
        Log.Add('sub');
        Error('');
    end;

    [EventSubscriber(ObjectType::Table, Database::"EEW Tog", 'OnBeforeValidateEvent', 'SubBeforePlain', false, false)]
    local procedure SubSubBeforePlain(var Rec: Record "EEW Tog")
    var
        Log: Codeunit "EEW Log";
    begin
        Log.Add('sub');
        Error('');
    end;

    [EventSubscriber(ObjectType::Table, Database::"EEW Tog", 'OnAfterValidateEvent', 'SubAfterOwn', false, false)]
    local procedure SubSubAfterOwn(var Rec: Record "EEW Tog")
    var
        Log: Codeunit "EEW Log";
    begin
        Log.Add('sub');
        Error('');
    end;

    [EventSubscriber(ObjectType::Table, Database::"EEW Tog", 'OnAfterValidateEvent', 'SubAfterPlain', false, false)]
    local procedure SubSubAfterPlain(var Rec: Record "EEW Tog")
    var
        Log: Codeunit "EEW Log";
    begin
        Log.Add('sub');
        Error('');
    end;
}

page 81892 "EEW List"
{
    PageType = List;
    SourceTable = "EEW Tog";
    ApplicationArea = All;


    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(WrOwn; Rec.WrOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrPlain; Rec.WrPlain)
                {
                    ApplicationArea = All;
                }
                field(WrCOwn; Rec.WrCOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrCPlain; Rec.WrCPlain)
                {
                    ApplicationArea = All;
                }
                field(RecWOwn; Rec.RecWOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(RecWPlain; Rec.RecWPlain)
                {
                    ApplicationArea = All;
                }
                field(SelfModOwn; Rec.SelfModOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SelfModPlain; Rec.SelfModPlain)
                {
                    ApplicationArea = All;
                }
                field(BoomOwn; Rec.BoomOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BoomPlain; Rec.BoomPlain)
                {
                    ApplicationArea = All;
                }
                field(TxtOwn; Rec.TxtOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TxtPlain; Rec.TxtPlain)
                {
                    ApplicationArea = All;
                }
                field(CodOwn; Rec.CodOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(CodPlain; Rec.CodPlain)
                {
                    ApplicationArea = All;
                }
                field(NumOwn; Rec.NumOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(NumPlain; Rec.NumPlain)
                {
                    ApplicationArea = All;
                }
                field(DecOwn; Rec.DecOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DecPlain; Rec.DecPlain)
                {
                    ApplicationArea = All;
                }
                field(DteOwn; Rec.DteOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DtePlain; Rec.DtePlain)
                {
                    ApplicationArea = All;
                }
                field(SubBeforeOwn; Rec.SubBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubBeforePlain; Rec.SubBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(SubAfterOwn; Rec.SubAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubAfterPlain; Rec.SubAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(TeBeforeOwn; Rec.TeBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeBeforePlain; Rec.TeBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(TeAfterOwn; Rec.TeAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeAfterPlain; Rec.TeAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ViaOwn; Rec.ViaOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(InnerPlain, not Rec.InnerPlain);
                        Log.Add('page after');
                    end;
                }
                field(TeFieldOwn; Rec.TeFieldOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeFieldPlain; Rec.TeFieldPlain)
                {
                    ApplicationArea = All;
                }
                field(InnerPlain; Rec.InnerPlain) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Dump)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    T: Record "EEW Tog" temporary;
                    Log: Codeunit "EEW Log";
                begin
                    if not Rec.IsTemporary() then
                        exit;
                    T.Copy(Rec, true);
                    T.Reset();
                    if T.FindSet() then
                        repeat
                            Log.Add(T.Describe());
                        until T.Next() = 0;
                end;
            }
        }
    }
}

page 81893 "EEW Card"
{
    PageType = Card;
    SourceTable = "EEW Tog";
    ApplicationArea = All;


    layout
    {
        area(Content)
        {
            group(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(WrOwn; Rec.WrOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrPlain; Rec.WrPlain)
                {
                    ApplicationArea = All;
                }
                field(WrCOwn; Rec.WrCOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrCPlain; Rec.WrCPlain)
                {
                    ApplicationArea = All;
                }
                field(RecWOwn; Rec.RecWOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(RecWPlain; Rec.RecWPlain)
                {
                    ApplicationArea = All;
                }
                field(SelfModOwn; Rec.SelfModOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SelfModPlain; Rec.SelfModPlain)
                {
                    ApplicationArea = All;
                }
                field(BoomOwn; Rec.BoomOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BoomPlain; Rec.BoomPlain)
                {
                    ApplicationArea = All;
                }
                field(TxtOwn; Rec.TxtOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TxtPlain; Rec.TxtPlain)
                {
                    ApplicationArea = All;
                }
                field(CodOwn; Rec.CodOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(CodPlain; Rec.CodPlain)
                {
                    ApplicationArea = All;
                }
                field(NumOwn; Rec.NumOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(NumPlain; Rec.NumPlain)
                {
                    ApplicationArea = All;
                }
                field(DecOwn; Rec.DecOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DecPlain; Rec.DecPlain)
                {
                    ApplicationArea = All;
                }
                field(DteOwn; Rec.DteOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DtePlain; Rec.DtePlain)
                {
                    ApplicationArea = All;
                }
                field(SubBeforeOwn; Rec.SubBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubBeforePlain; Rec.SubBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(SubAfterOwn; Rec.SubAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubAfterPlain; Rec.SubAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(TeBeforeOwn; Rec.TeBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeBeforePlain; Rec.TeBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(TeAfterOwn; Rec.TeAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeAfterPlain; Rec.TeAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ViaOwn; Rec.ViaOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(InnerPlain, not Rec.InnerPlain);
                        Log.Add('page after');
                    end;
                }
                field(TeFieldOwn; Rec.TeFieldOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeFieldPlain; Rec.TeFieldPlain)
                {
                    ApplicationArea = All;
                }
                field(InnerPlain; Rec.InnerPlain) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Dump)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    T: Record "EEW Tog" temporary;
                    Log: Codeunit "EEW Log";
                begin
                    if not Rec.IsTemporary() then
                        exit;
                    T.Copy(Rec, true);
                    T.Reset();
                    if T.FindSet() then
                        repeat
                            Log.Add(T.Describe());
                        until T.Next() = 0;
                end;
            }
        }
    }
}

page 81894 "EEW Wksh"
{
    PageType = Worksheet;
    SourceTable = "EEW Tog";
    ApplicationArea = All;


    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(WrOwn; Rec.WrOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrPlain; Rec.WrPlain)
                {
                    ApplicationArea = All;
                }
                field(WrCOwn; Rec.WrCOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrCPlain; Rec.WrCPlain)
                {
                    ApplicationArea = All;
                }
                field(RecWOwn; Rec.RecWOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(RecWPlain; Rec.RecWPlain)
                {
                    ApplicationArea = All;
                }
                field(SelfModOwn; Rec.SelfModOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SelfModPlain; Rec.SelfModPlain)
                {
                    ApplicationArea = All;
                }
                field(BoomOwn; Rec.BoomOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BoomPlain; Rec.BoomPlain)
                {
                    ApplicationArea = All;
                }
                field(TxtOwn; Rec.TxtOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TxtPlain; Rec.TxtPlain)
                {
                    ApplicationArea = All;
                }
                field(CodOwn; Rec.CodOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(CodPlain; Rec.CodPlain)
                {
                    ApplicationArea = All;
                }
                field(NumOwn; Rec.NumOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(NumPlain; Rec.NumPlain)
                {
                    ApplicationArea = All;
                }
                field(DecOwn; Rec.DecOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DecPlain; Rec.DecPlain)
                {
                    ApplicationArea = All;
                }
                field(DteOwn; Rec.DteOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DtePlain; Rec.DtePlain)
                {
                    ApplicationArea = All;
                }
                field(SubBeforeOwn; Rec.SubBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubBeforePlain; Rec.SubBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(SubAfterOwn; Rec.SubAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubAfterPlain; Rec.SubAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(TeBeforeOwn; Rec.TeBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeBeforePlain; Rec.TeBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(TeAfterOwn; Rec.TeAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeAfterPlain; Rec.TeAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ViaOwn; Rec.ViaOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(InnerPlain, not Rec.InnerPlain);
                        Log.Add('page after');
                    end;
                }
                field(TeFieldOwn; Rec.TeFieldOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeFieldPlain; Rec.TeFieldPlain)
                {
                    ApplicationArea = All;
                }
                field(InnerPlain; Rec.InnerPlain) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Dump)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    T: Record "EEW Tog" temporary;
                    Log: Codeunit "EEW Log";
                begin
                    if not Rec.IsTemporary() then
                        exit;
                    T.Copy(Rec, true);
                    T.Reset();
                    if T.FindSet() then
                        repeat
                            Log.Add(T.Describe());
                        until T.Next() = 0;
                end;
            }
        }
    }
}

page 81895 "EEW Doc"
{
    PageType = Document;
    SourceTable = "EEW Tog";
    ApplicationArea = All;


    layout
    {
        area(Content)
        {
            group(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(WrOwn; Rec.WrOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrPlain; Rec.WrPlain)
                {
                    ApplicationArea = All;
                }
                field(WrCOwn; Rec.WrCOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrCPlain; Rec.WrCPlain)
                {
                    ApplicationArea = All;
                }
                field(RecWOwn; Rec.RecWOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(RecWPlain; Rec.RecWPlain)
                {
                    ApplicationArea = All;
                }
                field(SelfModOwn; Rec.SelfModOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SelfModPlain; Rec.SelfModPlain)
                {
                    ApplicationArea = All;
                }
                field(BoomOwn; Rec.BoomOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BoomPlain; Rec.BoomPlain)
                {
                    ApplicationArea = All;
                }
                field(TxtOwn; Rec.TxtOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TxtPlain; Rec.TxtPlain)
                {
                    ApplicationArea = All;
                }
                field(CodOwn; Rec.CodOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(CodPlain; Rec.CodPlain)
                {
                    ApplicationArea = All;
                }
                field(NumOwn; Rec.NumOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(NumPlain; Rec.NumPlain)
                {
                    ApplicationArea = All;
                }
                field(DecOwn; Rec.DecOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DecPlain; Rec.DecPlain)
                {
                    ApplicationArea = All;
                }
                field(DteOwn; Rec.DteOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DtePlain; Rec.DtePlain)
                {
                    ApplicationArea = All;
                }
                field(SubBeforeOwn; Rec.SubBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubBeforePlain; Rec.SubBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(SubAfterOwn; Rec.SubAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubAfterPlain; Rec.SubAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(TeBeforeOwn; Rec.TeBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeBeforePlain; Rec.TeBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(TeAfterOwn; Rec.TeAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeAfterPlain; Rec.TeAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ViaOwn; Rec.ViaOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(InnerPlain, not Rec.InnerPlain);
                        Log.Add('page after');
                    end;
                }
                field(TeFieldOwn; Rec.TeFieldOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeFieldPlain; Rec.TeFieldPlain)
                {
                    ApplicationArea = All;
                }
                field(InnerPlain; Rec.InnerPlain) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Dump)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    T: Record "EEW Tog" temporary;
                    Log: Codeunit "EEW Log";
                begin
                    if not Rec.IsTemporary() then
                        exit;
                    T.Copy(Rec, true);
                    T.Reset();
                    if T.FindSet() then
                        repeat
                            Log.Add(T.Describe());
                        until T.Next() = 0;
                end;
            }
        }
    }
}

page 81896 "EEW LP"
{
    PageType = ListPart;
    SourceTable = "EEW Tog";
    ApplicationArea = All;


    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(WrOwn; Rec.WrOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrPlain; Rec.WrPlain)
                {
                    ApplicationArea = All;
                }
                field(WrCOwn; Rec.WrCOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrCPlain; Rec.WrCPlain)
                {
                    ApplicationArea = All;
                }
                field(RecWOwn; Rec.RecWOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(RecWPlain; Rec.RecWPlain)
                {
                    ApplicationArea = All;
                }
                field(SelfModOwn; Rec.SelfModOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SelfModPlain; Rec.SelfModPlain)
                {
                    ApplicationArea = All;
                }
                field(BoomOwn; Rec.BoomOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BoomPlain; Rec.BoomPlain)
                {
                    ApplicationArea = All;
                }
                field(TxtOwn; Rec.TxtOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TxtPlain; Rec.TxtPlain)
                {
                    ApplicationArea = All;
                }
                field(CodOwn; Rec.CodOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(CodPlain; Rec.CodPlain)
                {
                    ApplicationArea = All;
                }
                field(NumOwn; Rec.NumOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(NumPlain; Rec.NumPlain)
                {
                    ApplicationArea = All;
                }
                field(DecOwn; Rec.DecOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DecPlain; Rec.DecPlain)
                {
                    ApplicationArea = All;
                }
                field(DteOwn; Rec.DteOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DtePlain; Rec.DtePlain)
                {
                    ApplicationArea = All;
                }
                field(SubBeforeOwn; Rec.SubBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubBeforePlain; Rec.SubBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(SubAfterOwn; Rec.SubAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubAfterPlain; Rec.SubAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(TeBeforeOwn; Rec.TeBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeBeforePlain; Rec.TeBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(TeAfterOwn; Rec.TeAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeAfterPlain; Rec.TeAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ViaOwn; Rec.ViaOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(InnerPlain, not Rec.InnerPlain);
                        Log.Add('page after');
                    end;
                }
                field(TeFieldOwn; Rec.TeFieldOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeFieldPlain; Rec.TeFieldPlain)
                {
                    ApplicationArea = All;
                }
                field(InnerPlain; Rec.InnerPlain) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Dump)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    T: Record "EEW Tog" temporary;
                    Log: Codeunit "EEW Log";
                begin
                    if not Rec.IsTemporary() then
                        exit;
                    T.Copy(Rec, true);
                    T.Reset();
                    if T.FindSet() then
                        repeat
                            Log.Add(T.Describe());
                        until T.Next() = 0;
                end;
            }
        }
    }
}

page 81897 "EEW CP"
{
    PageType = CardPart;
    SourceTable = "EEW Tog";
    ApplicationArea = All;


    layout
    {
        area(Content)
        {
            group(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(WrOwn; Rec.WrOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrPlain; Rec.WrPlain)
                {
                    ApplicationArea = All;
                }
                field(WrCOwn; Rec.WrCOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrCPlain; Rec.WrCPlain)
                {
                    ApplicationArea = All;
                }
                field(RecWOwn; Rec.RecWOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(RecWPlain; Rec.RecWPlain)
                {
                    ApplicationArea = All;
                }
                field(SelfModOwn; Rec.SelfModOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SelfModPlain; Rec.SelfModPlain)
                {
                    ApplicationArea = All;
                }
                field(BoomOwn; Rec.BoomOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BoomPlain; Rec.BoomPlain)
                {
                    ApplicationArea = All;
                }
                field(TxtOwn; Rec.TxtOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TxtPlain; Rec.TxtPlain)
                {
                    ApplicationArea = All;
                }
                field(CodOwn; Rec.CodOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(CodPlain; Rec.CodPlain)
                {
                    ApplicationArea = All;
                }
                field(NumOwn; Rec.NumOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(NumPlain; Rec.NumPlain)
                {
                    ApplicationArea = All;
                }
                field(DecOwn; Rec.DecOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DecPlain; Rec.DecPlain)
                {
                    ApplicationArea = All;
                }
                field(DteOwn; Rec.DteOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DtePlain; Rec.DtePlain)
                {
                    ApplicationArea = All;
                }
                field(SubBeforeOwn; Rec.SubBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubBeforePlain; Rec.SubBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(SubAfterOwn; Rec.SubAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubAfterPlain; Rec.SubAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(TeBeforeOwn; Rec.TeBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeBeforePlain; Rec.TeBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(TeAfterOwn; Rec.TeAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeAfterPlain; Rec.TeAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ViaOwn; Rec.ViaOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(InnerPlain, not Rec.InnerPlain);
                        Log.Add('page after');
                    end;
                }
                field(TeFieldOwn; Rec.TeFieldOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeFieldPlain; Rec.TeFieldPlain)
                {
                    ApplicationArea = All;
                }
                field(InnerPlain; Rec.InnerPlain) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Dump)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    T: Record "EEW Tog" temporary;
                    Log: Codeunit "EEW Log";
                begin
                    if not Rec.IsTemporary() then
                        exit;
                    T.Copy(Rec, true);
                    T.Reset();
                    if T.FindSet() then
                        repeat
                            Log.Add(T.Describe());
                        until T.Next() = 0;
                end;
            }
        }
    }
}

page 81898 "EEW CardLP"
{
    PageType = Card;
    SourceTable = "EEW Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            part(Lines; "EEW LP") { ApplicationArea = All; }
        }
    }
}

page 81899 "EEW DocLP"
{
    PageType = Document;
    SourceTable = "EEW Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            part(Lines; "EEW LP") { ApplicationArea = All; }
        }
    }
}

page 81900 "EEW CardCP"
{
    PageType = Card;
    SourceTable = "EEW Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            part(Lines; "EEW CP") { ApplicationArea = All; }
        }
    }
}

page 81901 "EEW List Tmp"
{
    PageType = List;
    SourceTable = "EEW Tog";
    ApplicationArea = All;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(WrOwn; Rec.WrOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrPlain; Rec.WrPlain)
                {
                    ApplicationArea = All;
                }
                field(WrCOwn; Rec.WrCOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrCPlain; Rec.WrCPlain)
                {
                    ApplicationArea = All;
                }
                field(RecWOwn; Rec.RecWOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(RecWPlain; Rec.RecWPlain)
                {
                    ApplicationArea = All;
                }
                field(SelfModOwn; Rec.SelfModOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SelfModPlain; Rec.SelfModPlain)
                {
                    ApplicationArea = All;
                }
                field(BoomOwn; Rec.BoomOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BoomPlain; Rec.BoomPlain)
                {
                    ApplicationArea = All;
                }
                field(TxtOwn; Rec.TxtOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TxtPlain; Rec.TxtPlain)
                {
                    ApplicationArea = All;
                }
                field(CodOwn; Rec.CodOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(CodPlain; Rec.CodPlain)
                {
                    ApplicationArea = All;
                }
                field(NumOwn; Rec.NumOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(NumPlain; Rec.NumPlain)
                {
                    ApplicationArea = All;
                }
                field(DecOwn; Rec.DecOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DecPlain; Rec.DecPlain)
                {
                    ApplicationArea = All;
                }
                field(DteOwn; Rec.DteOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DtePlain; Rec.DtePlain)
                {
                    ApplicationArea = All;
                }
                field(SubBeforeOwn; Rec.SubBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubBeforePlain; Rec.SubBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(SubAfterOwn; Rec.SubAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubAfterPlain; Rec.SubAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(TeBeforeOwn; Rec.TeBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeBeforePlain; Rec.TeBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(TeAfterOwn; Rec.TeAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeAfterPlain; Rec.TeAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ViaOwn; Rec.ViaOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(InnerPlain, not Rec.InnerPlain);
                        Log.Add('page after');
                    end;
                }
                field(TeFieldOwn; Rec.TeFieldOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeFieldPlain; Rec.TeFieldPlain)
                {
                    ApplicationArea = All;
                }
                field(InnerPlain; Rec.InnerPlain) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Dump)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    T: Record "EEW Tog" temporary;
                    Log: Codeunit "EEW Log";
                begin
                    if not Rec.IsTemporary() then
                        exit;
                    T.Copy(Rec, true);
                    T.Reset();
                    if T.FindSet() then
                        repeat
                            Log.Add(T.Describe());
                        until T.Next() = 0;
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Seeder: Codeunit "EEW Seeder";
    begin
        Seeder.Rows(Rec);
        if Rec.FindFirst() then;
    end;
}

page 81902 "EEW Card Tmp"
{
    PageType = Card;
    SourceTable = "EEW Tog";
    ApplicationArea = All;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(WrOwn; Rec.WrOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrPlain; Rec.WrPlain)
                {
                    ApplicationArea = All;
                }
                field(WrCOwn; Rec.WrCOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrCPlain; Rec.WrCPlain)
                {
                    ApplicationArea = All;
                }
                field(RecWOwn; Rec.RecWOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(RecWPlain; Rec.RecWPlain)
                {
                    ApplicationArea = All;
                }
                field(SelfModOwn; Rec.SelfModOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SelfModPlain; Rec.SelfModPlain)
                {
                    ApplicationArea = All;
                }
                field(BoomOwn; Rec.BoomOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BoomPlain; Rec.BoomPlain)
                {
                    ApplicationArea = All;
                }
                field(TxtOwn; Rec.TxtOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TxtPlain; Rec.TxtPlain)
                {
                    ApplicationArea = All;
                }
                field(CodOwn; Rec.CodOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(CodPlain; Rec.CodPlain)
                {
                    ApplicationArea = All;
                }
                field(NumOwn; Rec.NumOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(NumPlain; Rec.NumPlain)
                {
                    ApplicationArea = All;
                }
                field(DecOwn; Rec.DecOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DecPlain; Rec.DecPlain)
                {
                    ApplicationArea = All;
                }
                field(DteOwn; Rec.DteOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DtePlain; Rec.DtePlain)
                {
                    ApplicationArea = All;
                }
                field(SubBeforeOwn; Rec.SubBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubBeforePlain; Rec.SubBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(SubAfterOwn; Rec.SubAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubAfterPlain; Rec.SubAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(TeBeforeOwn; Rec.TeBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeBeforePlain; Rec.TeBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(TeAfterOwn; Rec.TeAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeAfterPlain; Rec.TeAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ViaOwn; Rec.ViaOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(InnerPlain, not Rec.InnerPlain);
                        Log.Add('page after');
                    end;
                }
                field(TeFieldOwn; Rec.TeFieldOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeFieldPlain; Rec.TeFieldPlain)
                {
                    ApplicationArea = All;
                }
                field(InnerPlain; Rec.InnerPlain) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Dump)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    T: Record "EEW Tog" temporary;
                    Log: Codeunit "EEW Log";
                begin
                    if not Rec.IsTemporary() then
                        exit;
                    T.Copy(Rec, true);
                    T.Reset();
                    if T.FindSet() then
                        repeat
                            Log.Add(T.Describe());
                        until T.Next() = 0;
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Seeder: Codeunit "EEW Seeder";
    begin
        Seeder.Rows(Rec);
        if Rec.FindFirst() then;
    end;
}

page 81903 "EEW Wksh Tmp"
{
    PageType = Worksheet;
    SourceTable = "EEW Tog";
    ApplicationArea = All;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(WrOwn; Rec.WrOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrPlain; Rec.WrPlain)
                {
                    ApplicationArea = All;
                }
                field(WrCOwn; Rec.WrCOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrCPlain; Rec.WrCPlain)
                {
                    ApplicationArea = All;
                }
                field(RecWOwn; Rec.RecWOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(RecWPlain; Rec.RecWPlain)
                {
                    ApplicationArea = All;
                }
                field(SelfModOwn; Rec.SelfModOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SelfModPlain; Rec.SelfModPlain)
                {
                    ApplicationArea = All;
                }
                field(BoomOwn; Rec.BoomOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BoomPlain; Rec.BoomPlain)
                {
                    ApplicationArea = All;
                }
                field(TxtOwn; Rec.TxtOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TxtPlain; Rec.TxtPlain)
                {
                    ApplicationArea = All;
                }
                field(CodOwn; Rec.CodOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(CodPlain; Rec.CodPlain)
                {
                    ApplicationArea = All;
                }
                field(NumOwn; Rec.NumOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(NumPlain; Rec.NumPlain)
                {
                    ApplicationArea = All;
                }
                field(DecOwn; Rec.DecOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DecPlain; Rec.DecPlain)
                {
                    ApplicationArea = All;
                }
                field(DteOwn; Rec.DteOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DtePlain; Rec.DtePlain)
                {
                    ApplicationArea = All;
                }
                field(SubBeforeOwn; Rec.SubBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubBeforePlain; Rec.SubBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(SubAfterOwn; Rec.SubAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubAfterPlain; Rec.SubAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(TeBeforeOwn; Rec.TeBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeBeforePlain; Rec.TeBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(TeAfterOwn; Rec.TeAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeAfterPlain; Rec.TeAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ViaOwn; Rec.ViaOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(InnerPlain, not Rec.InnerPlain);
                        Log.Add('page after');
                    end;
                }
                field(TeFieldOwn; Rec.TeFieldOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeFieldPlain; Rec.TeFieldPlain)
                {
                    ApplicationArea = All;
                }
                field(InnerPlain; Rec.InnerPlain) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Dump)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    T: Record "EEW Tog" temporary;
                    Log: Codeunit "EEW Log";
                begin
                    if not Rec.IsTemporary() then
                        exit;
                    T.Copy(Rec, true);
                    T.Reset();
                    if T.FindSet() then
                        repeat
                            Log.Add(T.Describe());
                        until T.Next() = 0;
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Seeder: Codeunit "EEW Seeder";
    begin
        Seeder.Rows(Rec);
        if Rec.FindFirst() then;
    end;
}

page 81904 "EEW Doc Tmp"
{
    PageType = Document;
    SourceTable = "EEW Tog";
    ApplicationArea = All;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(WrOwn; Rec.WrOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrPlain; Rec.WrPlain)
                {
                    ApplicationArea = All;
                }
                field(WrCOwn; Rec.WrCOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrCPlain; Rec.WrCPlain)
                {
                    ApplicationArea = All;
                }
                field(RecWOwn; Rec.RecWOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(RecWPlain; Rec.RecWPlain)
                {
                    ApplicationArea = All;
                }
                field(SelfModOwn; Rec.SelfModOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SelfModPlain; Rec.SelfModPlain)
                {
                    ApplicationArea = All;
                }
                field(BoomOwn; Rec.BoomOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BoomPlain; Rec.BoomPlain)
                {
                    ApplicationArea = All;
                }
                field(TxtOwn; Rec.TxtOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TxtPlain; Rec.TxtPlain)
                {
                    ApplicationArea = All;
                }
                field(CodOwn; Rec.CodOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(CodPlain; Rec.CodPlain)
                {
                    ApplicationArea = All;
                }
                field(NumOwn; Rec.NumOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(NumPlain; Rec.NumPlain)
                {
                    ApplicationArea = All;
                }
                field(DecOwn; Rec.DecOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DecPlain; Rec.DecPlain)
                {
                    ApplicationArea = All;
                }
                field(DteOwn; Rec.DteOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DtePlain; Rec.DtePlain)
                {
                    ApplicationArea = All;
                }
                field(SubBeforeOwn; Rec.SubBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubBeforePlain; Rec.SubBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(SubAfterOwn; Rec.SubAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubAfterPlain; Rec.SubAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(TeBeforeOwn; Rec.TeBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeBeforePlain; Rec.TeBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(TeAfterOwn; Rec.TeAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeAfterPlain; Rec.TeAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ViaOwn; Rec.ViaOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(InnerPlain, not Rec.InnerPlain);
                        Log.Add('page after');
                    end;
                }
                field(TeFieldOwn; Rec.TeFieldOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeFieldPlain; Rec.TeFieldPlain)
                {
                    ApplicationArea = All;
                }
                field(InnerPlain; Rec.InnerPlain) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Dump)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    T: Record "EEW Tog" temporary;
                    Log: Codeunit "EEW Log";
                begin
                    if not Rec.IsTemporary() then
                        exit;
                    T.Copy(Rec, true);
                    T.Reset();
                    if T.FindSet() then
                        repeat
                            Log.Add(T.Describe());
                        until T.Next() = 0;
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Seeder: Codeunit "EEW Seeder";
    begin
        Seeder.Rows(Rec);
        if Rec.FindFirst() then;
    end;
}

page 81905 "EEW LP Tmp"
{
    PageType = ListPart;
    SourceTable = "EEW Tog";
    ApplicationArea = All;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(WrOwn; Rec.WrOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrPlain; Rec.WrPlain)
                {
                    ApplicationArea = All;
                }
                field(WrCOwn; Rec.WrCOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrCPlain; Rec.WrCPlain)
                {
                    ApplicationArea = All;
                }
                field(RecWOwn; Rec.RecWOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(RecWPlain; Rec.RecWPlain)
                {
                    ApplicationArea = All;
                }
                field(SelfModOwn; Rec.SelfModOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SelfModPlain; Rec.SelfModPlain)
                {
                    ApplicationArea = All;
                }
                field(BoomOwn; Rec.BoomOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BoomPlain; Rec.BoomPlain)
                {
                    ApplicationArea = All;
                }
                field(TxtOwn; Rec.TxtOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TxtPlain; Rec.TxtPlain)
                {
                    ApplicationArea = All;
                }
                field(CodOwn; Rec.CodOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(CodPlain; Rec.CodPlain)
                {
                    ApplicationArea = All;
                }
                field(NumOwn; Rec.NumOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(NumPlain; Rec.NumPlain)
                {
                    ApplicationArea = All;
                }
                field(DecOwn; Rec.DecOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DecPlain; Rec.DecPlain)
                {
                    ApplicationArea = All;
                }
                field(DteOwn; Rec.DteOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DtePlain; Rec.DtePlain)
                {
                    ApplicationArea = All;
                }
                field(SubBeforeOwn; Rec.SubBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubBeforePlain; Rec.SubBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(SubAfterOwn; Rec.SubAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubAfterPlain; Rec.SubAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(TeBeforeOwn; Rec.TeBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeBeforePlain; Rec.TeBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(TeAfterOwn; Rec.TeAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeAfterPlain; Rec.TeAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ViaOwn; Rec.ViaOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(InnerPlain, not Rec.InnerPlain);
                        Log.Add('page after');
                    end;
                }
                field(TeFieldOwn; Rec.TeFieldOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeFieldPlain; Rec.TeFieldPlain)
                {
                    ApplicationArea = All;
                }
                field(InnerPlain; Rec.InnerPlain) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Dump)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    T: Record "EEW Tog" temporary;
                    Log: Codeunit "EEW Log";
                begin
                    if not Rec.IsTemporary() then
                        exit;
                    T.Copy(Rec, true);
                    T.Reset();
                    if T.FindSet() then
                        repeat
                            Log.Add(T.Describe());
                        until T.Next() = 0;
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Seeder: Codeunit "EEW Seeder";
    begin
        Seeder.Rows(Rec);
        if Rec.FindFirst() then;
    end;
}

page 81906 "EEW CP Tmp"
{
    PageType = CardPart;
    SourceTable = "EEW Tog";
    ApplicationArea = All;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(DirectOwn; Rec.DirectOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DirectPlain; Rec.DirectPlain)
                {
                    ApplicationArea = All;
                }
                field(AskOwn; Rec.AskOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(AskPlain; Rec.AskPlain)
                {
                    ApplicationArea = All;
                }
                field(WrOwn; Rec.WrOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrPlain; Rec.WrPlain)
                {
                    ApplicationArea = All;
                }
                field(WrCOwn; Rec.WrCOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(WrCPlain; Rec.WrCPlain)
                {
                    ApplicationArea = All;
                }
                field(RecWOwn; Rec.RecWOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(RecWPlain; Rec.RecWPlain)
                {
                    ApplicationArea = All;
                }
                field(SelfModOwn; Rec.SelfModOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SelfModPlain; Rec.SelfModPlain)
                {
                    ApplicationArea = All;
                }
                field(BoomOwn; Rec.BoomOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(BoomPlain; Rec.BoomPlain)
                {
                    ApplicationArea = All;
                }
                field(TxtOwn; Rec.TxtOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TxtPlain; Rec.TxtPlain)
                {
                    ApplicationArea = All;
                }
                field(CodOwn; Rec.CodOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(CodPlain; Rec.CodPlain)
                {
                    ApplicationArea = All;
                }
                field(NumOwn; Rec.NumOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(NumPlain; Rec.NumPlain)
                {
                    ApplicationArea = All;
                }
                field(DecOwn; Rec.DecOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DecPlain; Rec.DecPlain)
                {
                    ApplicationArea = All;
                }
                field(DteOwn; Rec.DteOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(DtePlain; Rec.DtePlain)
                {
                    ApplicationArea = All;
                }
                field(SubBeforeOwn; Rec.SubBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubBeforePlain; Rec.SubBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(SubAfterOwn; Rec.SubAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(SubAfterPlain; Rec.SubAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(TeBeforeOwn; Rec.TeBeforeOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeBeforePlain; Rec.TeBeforePlain)
                {
                    ApplicationArea = All;
                }
                field(TeAfterOwn; Rec.TeAfterOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeAfterPlain; Rec.TeAfterPlain)
                {
                    ApplicationArea = All;
                }
                field(ViaOwn; Rec.ViaOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page before');
                        Rec.Validate(InnerPlain, not Rec.InnerPlain);
                        Log.Add('page after');
                    end;
                }
                field(TeFieldOwn; Rec.TeFieldOwn)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    var
                        Log: Codeunit "EEW Log";
                    begin
                        Log.Add('page');
                    end;
                }
                field(TeFieldPlain; Rec.TeFieldPlain)
                {
                    ApplicationArea = All;
                }
                field(InnerPlain; Rec.InnerPlain) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Dump)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    T: Record "EEW Tog" temporary;
                    Log: Codeunit "EEW Log";
                begin
                    if not Rec.IsTemporary() then
                        exit;
                    T.Copy(Rec, true);
                    T.Reset();
                    if T.FindSet() then
                        repeat
                            Log.Add(T.Describe());
                        until T.Next() = 0;
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Seeder: Codeunit "EEW Seeder";
    begin
        Seeder.Rows(Rec);
        if Rec.FindFirst() then;
    end;
}

page 81907 "EEW CardLP Tmp"
{
    PageType = Card;
    SourceTable = "EEW Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            part(Lines; "EEW LP Tmp") { ApplicationArea = All; }
        }
    }
}

page 81908 "EEW DocLP Tmp"
{
    PageType = Document;
    SourceTable = "EEW Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            part(Lines; "EEW LP Tmp") { ApplicationArea = All; }
        }
    }
}

page 81909 "EEW CardCP Tmp"
{
    PageType = Card;
    SourceTable = "EEW Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            part(Lines; "EEW CP Tmp") { ApplicationArea = All; }
        }
    }
}

codeunit 81895 "EEW Seeder"
{
    procedure Rows(var Tog: Record "EEW Tog")
    begin
        Tog.Init();
        Tog."Code" := 'F1';
        Tog.DirectOwn := true;
        Tog.DirectPlain := true;
        Tog.AskOwn := true;
        Tog.AskPlain := true;
        Tog.WrOwn := true;
        Tog.WrPlain := true;
        Tog.WrCOwn := true;
        Tog.WrCPlain := true;
        Tog.RecWOwn := true;
        Tog.RecWPlain := true;
        Tog.SelfModOwn := true;
        Tog.SelfModPlain := true;
        Tog.BoomOwn := true;
        Tog.BoomPlain := true;
        Tog.TxtOwn := 'old';
        Tog.TxtPlain := 'old';
        Tog.CodOwn := 'OLD';
        Tog.CodPlain := 'OLD';
        Tog.NumOwn := 5;
        Tog.NumPlain := 5;
        Tog.DecOwn := 5.5;
        Tog.DecPlain := 5.5;
        Tog.DteOwn := 20250101D;
        Tog.DtePlain := 20250101D;
        Tog.SubBeforeOwn := true;
        Tog.SubBeforePlain := true;
        Tog.SubAfterOwn := true;
        Tog.SubAfterPlain := true;
        Tog.TeBeforeOwn := true;
        Tog.TeBeforePlain := true;
        Tog.TeAfterOwn := true;
        Tog.TeAfterPlain := true;
        Tog.ViaOwn := true;
        Tog.InnerPlain := true;
        Tog.TeFieldOwn := true;
        Tog.TeFieldPlain := true;
        Tog.Insert();
        Tog."Code" := 'F2';
        Tog.Insert();
    end;
}

codeunit 81892 "EEW Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "EEW Log";

    local procedure Seed()
    var
        Tog: Record "EEW Tog";
        Head: Record "EEW Head";
        Db: Record "EEW Db";
        Seeder: Codeunit "EEW Seeder";
    begin
        Tog.DeleteAll();
        Head.DeleteAll();
        Db.DeleteAll();
        Seeder.Rows(Tog);
        Head."Code" := 'H1';
        Head.Insert();
        Db."Code" := 'S';
        Db.Insert();
        Log.Take();
        ClearLastError();
    end;

    local procedure Db() R: Text
    var
        D: Record "EEW Db";
    begin
        if D.FindSet() then
            repeat
                R += D."Code" + ':' + D.Note + ',';
            until D.Next() = 0;
    end;

    local procedure Rows() R: Text
    var
        Tog: Record "EEW Tog";
    begin
        if Tog.FindSet() then
            repeat
                if Tog."Code" <> 'F2' then
                    R += Tog.Describe() + ' ';
            until Tog.Next() = 0;
    end;

    [ConfirmHandler]
    procedure No(Question: Text[1024]; var Reply: Boolean)
    begin
        Log.Add('confirm');
        Reply := false;
    end;

    [Test]
    procedure List_WrOwn_Stored()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.WrOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.WrOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=Yes note= code=F1 db=NEW:,S:touched, later=[] closed db=NEW:,S:touched, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure List_RecWOwn_Stored()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.RecWOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.RecWOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=Yes note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure List_SelfModOwn_Stored()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.SelfModOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.SelfModOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table;modified; ctl=Yes note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure List_TxtOwn_Stored()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.TxtOwn.SetValue('new');
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.TxtOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=old note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure List_CodOwn_Stored()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.CodOwn.SetValue('NEW');
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.CodOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=OLD note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure List_DecOwn_Stored()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.DecOwn.SetValue(7.5);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DecOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=5.50 note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure List_DteOwn_Stored()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.DteOwn.SetValue(20250202D);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DteOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=1/1/2025 note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure List_TeBeforeOwn_Stored()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.TeBeforeOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.TeBeforeOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=ext; ctl=Yes note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure List_TeAfterPlain_Stored()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.TeAfterPlain.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.TeAfterPlain.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table;ext; ctl=Yes note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure List_TeFieldOwn_Stored()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.TeFieldOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.TeFieldOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=ext; ctl=Yes note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure List_ViaOwn_Stored()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.ViaOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.ViaOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=page before;table; ctl=Yes note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('No')]
    procedure List_AskPlain_Stored()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.AskPlain.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.AskPlain.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table;confirm; ctl=Yes note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure Card_NumPlain_Stored()
    var
        TP: TestPage "EEW Card";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.NumPlain.SetValue(7);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.NumPlain.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=5 note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure Card_TeAfterOwn_Stored()
    var
        TP: TestPage "EEW Card";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.TeAfterOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.TeAfterOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table;ext; ctl=Yes note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure Card_TeFieldPlain_Stored()
    var
        TP: TestPage "EEW Card";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.TeFieldPlain.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.TeFieldPlain.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=ext; ctl=Yes note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure Card_SubBeforeOwn_Stored()
    var
        TP: TestPage "EEW Card";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.SubBeforeOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.SubBeforeOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=sub; ctl=Yes note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure Card_WrPlain_Stored()
    var
        TP: TestPage "EEW Card";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.WrPlain.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.WrPlain.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=Yes note= code=F1 db=NEW:,S:touched, later=[] closed db=NEW:,S:touched, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure List_WrOwn_Stored_Commit()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        Commit();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.WrOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.WrOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=Yes note= code=F1 db=NEW:,S:touched, later=[] closed db=NEW:,S:touched, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure List_DirectOwn_Stored_NoteFirst()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        TP.Note.SetValue('first');
        Log.Take();
        TP.DirectOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=Yes note=first code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure Wksh_WrOwn_Stored()
    var
        TP: TestPage "EEW Wksh";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.WrOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.WrOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=Yes note= code=F1 db=NEW:,S:touched, later=[] closed db=NEW:,S:touched, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_TeBeforeOwn_Stored()
    var
        TP: TestPage "EEW Doc";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.TeBeforeOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.TeBeforeOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=ext; ctl=Yes note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure CardLP_TeFieldOwn_Stored()
    var
        TP: TestPage "EEW CardLP";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.First();
        Log.Take();
        TP.Lines.TeFieldOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.TeFieldOwn.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=ext; ctl=Yes note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure DocLP_TxtPlain_Stored()
    var
        TP: TestPage "EEW DocLP";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.First();
        Log.Take();
        TP.Lines.TxtPlain.SetValue('new');
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.TxtPlain.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=old note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure CardCP_ViaOwn_Stored()
    var
        TP: TestPage "EEW CardCP";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.First();
        Log.Take();
        TP.Lines.ViaOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.ViaOwn.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=page before;table; ctl=Yes note= code=F1 db=S:, later=[] closed db=S:, rows=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure List_DirectOwn_New()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        Log.Take();
        TP.DirectOwn.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code= db=S:, later=[] closed db=S:, rows=/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0|| F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure List_DirectPlain_NewKey()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        TP."Code".SetValue('N1');
        Log.Take();
        TP.DirectPlain.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectPlain.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code=N1 db=S:, later=[] closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25 N1/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure ListTmp_DirectOwn_Stored()
    var
        TP: TestPage "EEW List Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.DirectOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=Yes note= code=F1 db=S:, later=[] dump=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure ListTmp_DirectPlain_New()
    var
        TP: TestPage "EEW List Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        Log.Take();
        TP.DirectPlain.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectPlain.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code= db=S:, later=[] dump=/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||;F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure ListTmp_DirectOwn_NewKey()
    var
        TP: TestPage "EEW List Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        TP."Code".SetValue('N1');
        Log.Take();
        TP.DirectOwn.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code=N1 db=S:, later=[] dump=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;N1/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure Card_DirectOwn_New()
    var
        TP: TestPage "EEW Card";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        Log.Take();
        TP.DirectOwn.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code= db=S:, later=[] closed db=S:, rows=/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0|| F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure Card_DirectPlain_NewKey()
    var
        TP: TestPage "EEW Card";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        TP."Code".SetValue('N1');
        Log.Take();
        TP.DirectPlain.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectPlain.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code=N1 db=S:, later=[] closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25 N1/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure CardTmp_DirectOwn_Stored()
    var
        TP: TestPage "EEW Card Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.DirectOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=Yes note= code=F1 db=S:, later=[] dump=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure CardTmp_DirectPlain_New()
    var
        TP: TestPage "EEW Card Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        Log.Take();
        TP.DirectPlain.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectPlain.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code= db=S:, later=[] dump=/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||;F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure CardTmp_DirectOwn_NewKey()
    var
        TP: TestPage "EEW Card Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        TP."Code".SetValue('N1');
        Log.Take();
        TP.DirectOwn.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code=N1 db=S:, later=[] dump=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;N1/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure Wksh_DirectOwn_New()
    var
        TP: TestPage "EEW Wksh";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        Log.Take();
        TP.DirectOwn.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code= db=S:, later=[] closed db=S:, rows=/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0|| F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure Wksh_DirectPlain_NewKey()
    var
        TP: TestPage "EEW Wksh";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        TP."Code".SetValue('N1');
        Log.Take();
        TP.DirectPlain.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectPlain.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code=N1 db=S:, later=[] closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25 N1/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure WkshTmp_DirectOwn_Stored()
    var
        TP: TestPage "EEW Wksh Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.DirectOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=Yes note= code=F1 db=S:, later=[] dump=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure WkshTmp_DirectPlain_New()
    var
        TP: TestPage "EEW Wksh Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        Log.Take();
        TP.DirectPlain.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectPlain.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code= db=S:, later=[] dump=/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||;F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure WkshTmp_DirectOwn_NewKey()
    var
        TP: TestPage "EEW Wksh Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        TP."Code".SetValue('N1');
        Log.Take();
        TP.DirectOwn.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code=N1 db=S:, later=[] dump=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;N1/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_DirectOwn_New()
    var
        TP: TestPage "EEW Doc";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        Log.Take();
        TP.DirectOwn.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code= db=S:, later=[] closed db=S:, rows=/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0|| F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_DirectPlain_NewKey()
    var
        TP: TestPage "EEW Doc";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        TP."Code".SetValue('N1');
        Log.Take();
        TP.DirectPlain.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectPlain.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code=N1 db=S:, later=[] closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25 N1/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure DocTmp_DirectOwn_Stored()
    var
        TP: TestPage "EEW Doc Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.First();
        Log.Take();
        TP.DirectOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=Yes note= code=F1 db=S:, later=[] dump=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure DocTmp_DirectPlain_New()
    var
        TP: TestPage "EEW Doc Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        Log.Take();
        TP.DirectPlain.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectPlain.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code= db=S:, later=[] dump=/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||;F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure DocTmp_DirectOwn_NewKey()
    var
        TP: TestPage "EEW Doc Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        TP."Code".SetValue('N1');
        Log.Take();
        TP.DirectOwn.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.DirectOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code=N1 db=S:, later=[] dump=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;N1/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure CardLP_DirectOwn_New()
    var
        TP: TestPage "EEW CardLP";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.New();
        Log.Take();
        TP.Lines.DirectOwn.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.DirectOwn.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code= db=S:, later=[] closed db=S:, rows=/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0|| F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure CardLP_DirectPlain_NewKey()
    var
        TP: TestPage "EEW CardLP";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.New();
        TP.Lines."Code".SetValue('N1');
        Log.Take();
        TP.Lines.DirectPlain.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.DirectPlain.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code=N1 db=S:, later=[] closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25 N1/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure CardLPTmp_DirectOwn_Stored()
    var
        TP: TestPage "EEW CardLP Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.First();
        Log.Take();
        TP.Lines.DirectOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.DirectOwn.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Lines.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=Yes note= code=F1 db=S:, later=[] dump=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure CardLPTmp_DirectPlain_New()
    var
        TP: TestPage "EEW CardLP Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.New();
        Log.Take();
        TP.Lines.DirectPlain.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.DirectPlain.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Lines.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code= db=S:, later=[] dump=/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||;F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure CardLPTmp_DirectOwn_NewKey()
    var
        TP: TestPage "EEW CardLP Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.New();
        TP.Lines."Code".SetValue('N1');
        Log.Take();
        TP.Lines.DirectOwn.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.DirectOwn.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Lines.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code=N1 db=S:, later=[] dump=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;N1/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure DocLP_DirectOwn_New()
    var
        TP: TestPage "EEW DocLP";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.New();
        Log.Take();
        TP.Lines.DirectOwn.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.DirectOwn.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code= db=S:, later=[] closed db=S:, rows=/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0|| F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure DocLP_DirectPlain_NewKey()
    var
        TP: TestPage "EEW DocLP";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.New();
        TP.Lines."Code".SetValue('N1');
        Log.Take();
        TP.Lines.DirectPlain.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.DirectPlain.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code=N1 db=S:, later=[] closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25 N1/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure DocLPTmp_DirectOwn_Stored()
    var
        TP: TestPage "EEW DocLP Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.First();
        Log.Take();
        TP.Lines.DirectOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.DirectOwn.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Lines.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=Yes note= code=F1 db=S:, later=[] dump=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure DocLPTmp_DirectPlain_New()
    var
        TP: TestPage "EEW DocLP Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.New();
        Log.Take();
        TP.Lines.DirectPlain.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.DirectPlain.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Lines.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code= db=S:, later=[] dump=/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||;F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure DocLPTmp_DirectOwn_NewKey()
    var
        TP: TestPage "EEW DocLP Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.New();
        TP.Lines."Code".SetValue('N1');
        Log.Take();
        TP.Lines.DirectOwn.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.DirectOwn.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Lines.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code=N1 db=S:, later=[] dump=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;N1/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure CardCP_DirectOwn_New()
    var
        TP: TestPage "EEW CardCP";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.New();
        Log.Take();
        TP.Lines.DirectOwn.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.DirectOwn.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code= db=S:, later=[] closed db=S:, rows=/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0|| F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure CardCP_DirectPlain_NewKey()
    var
        TP: TestPage "EEW CardCP";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.New();
        TP.Lines."Code".SetValue('N1');
        Log.Take();
        TP.Lines.DirectPlain.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.DirectPlain.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code=N1 db=S:, later=[] closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25 N1/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure CardCPTmp_DirectOwn_Stored()
    var
        TP: TestPage "EEW CardCP Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.First();
        Log.Take();
        TP.Lines.DirectOwn.SetValue(false);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.DirectOwn.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Lines.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=Yes note= code=F1 db=S:, later=[] dump=F1/later/YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure CardCPTmp_DirectPlain_New()
    var
        TP: TestPage "EEW CardCP Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.New();
        Log.Take();
        TP.Lines.DirectPlain.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.DirectPlain.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Lines.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code= db=S:, later=[] dump=/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||;F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure CardCPTmp_DirectOwn_NewKey()
    var
        TP: TestPage "EEW CardCP Tmp";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.Lines.New();
        TP.Lines."Code".SetValue('N1');
        Log.Take();
        TP.Lines.DirectOwn.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.Lines.DirectOwn.Value() + ' note=' + TP.Lines.Note.Value() + ' code=' + TP.Lines."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Lines.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Lines.Dump.Invoke();
        R += ' dump=' + Log.Take();
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code=N1 db=S:, later=[] dump=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;F2//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25;N1/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||; closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure Card_TxtOwn_NewKey()
    var
        TP: TestPage "EEW Card";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        TP."Code".SetValue('N1');
        Log.Take();
        TP.TxtOwn.SetValue('new');
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.TxtOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl= note= code=N1 db=S:, later=[] closed db=S:, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25 N1/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||  endlog=');
        Observer.Verify();
    end;

    [Test]
    procedure List_WrOwn_NewKey()
    var
        TP: TestPage "EEW List";
        R: Text;
    begin
        Seed();
        TP.OpenEdit();
        TP.New();
        TP."Code".SetValue('N1');
        Log.Take();
        TP.WrOwn.SetValue(true);
        R := '[' + GetLastErrorText() + '] ' + GetLastErrorCode();
        R += ' log=' + Log.Take();
        R += ' ctl=' + TP.WrOwn.Value() + ' note=' + TP.Note.Value() + ' code=' + TP."Code".Value();
        R += ' db=' + Db();
        ClearLastError();
        TP.Note.SetValue('later');
        R += ' later=[' + GetLastErrorText() + ']';
        TP.Close();
        R += ' closed db=' + Db() + ' rows=' + Rows() + ' endlog=' + Log.Take();
        Observer.Observe('result', R);
        Observer.Expect('result', '[] NSValidateField:Dialog log=table; ctl=No note= code=N1 db=NEW:,S:touched, later=[] closed db=NEW:,S:touched, rows=F1//YYYYYYYYYYYYYYYYYYYYYYYY/old|old|OLD|OLD|5|5|5.5|5.5|01/01/25|01/01/25 N1/later/nnnnnnnnnnnnnnnnnnnnnnnn/||||0|0|0|0||  endlog=');
        Observer.Verify();
    end;
}
