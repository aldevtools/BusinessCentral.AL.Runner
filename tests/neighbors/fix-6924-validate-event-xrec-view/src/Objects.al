// Neighbors of the xRec a Validate hands its OnBeforeValidateEvent and OnAfterValidateEvent subscribers (al-runner issue 6924).
// A subscriber and the table procedure it calls (ReadX) read the xRec. One field per field kind and subscriber form.
table 56350 "NVX Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Val; Code[20]) { }
        field(3; Name; Text[30]) { }
        field(4; Trig; Code[20])
        {
            trigger OnValidate()
            begin
            end;
        }
        field(5; Guarded; Code[20]) { }
        field(6; OnlyRec; Code[20]) { }
        field(7; Two; Code[20]) { }
        field(8; Series; Code[20]) { }
        field(9; Pre; Code[20]) { }
        field(10; Man; Code[20]) { }
        field(11; Help; Code[20]) { }
        field(12; Chg; Code[20]) { }
        field(13; Own; Code[20]) { }
        field(15; BefTmp; Code[20]) { }
        field(16; Dec; Decimal) { }
        field(17; Dur; Duration) { }
        field(18; ByVal; Code[20]) { }
        field(19; Dual; Code[20]) { }
        field(20; ExtV; Code[20]) { }
        field(22; XChg; Code[20]) { }
        field(23; PlainP; Code[20]) { }
        field(24; StoreP; Code[20]) { }
        field(26; StoreW; Code[20]) { }
        field(21; Cnt; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NVX Row" where(Val = field(Val)));
        }
        field(27; NestOne; Code[20])
        {
            trigger OnValidate()
            begin
                Validate(Man, 'm');
            end;
        }
        field(28; NestFive; Code[20])
        {
            trigger OnValidate()
            begin
                Validate(Man, '1');
                Validate(Man, '2');
                Validate(Man, '3');
                Validate(Man, '4');
                Validate(Man, '5');
            end;
        }
        field(25; ExtT; Code[20]) { }
        field(29; ExtOther; Code[20]) { }
        field(14; TrigSingle; Code[20])
        {
            trigger OnValidate()
            begin
            end;
        }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
        key(ByVal; Val) { }
    }

    procedure ReadX()
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('X ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
    end;

    procedure PlainProc()
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('P ' + Format(Rec.Code));
    end;

    procedure StoreXProc()
    begin
        xRec.Name := 'STORED';
    end;

    procedure StoreWholeXProc()
    begin
        xRec := Rec;
    end;

    procedure ReadXView()
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('X ' + Log.View(xRec) + ' | ' + Log.View(Rec));
    end;

    procedure ValidateOwn()
    begin
        Validate(Own, 'own');
    end;
}

tableextension 56351 "NVX Row Ext" extends "NVX Row"
{
    fields
    {
        field(56350; ExtPlain; Code[20]) { }
        field(56351; ExtTrig; Code[20])
        {
            trigger OnValidate()
            begin
            end;
        }
        field(56352; ExtSingle; Code[20]) { }

        modify(Dual)
        {
            trigger OnBeforeValidate()
            var
                Dummy: Integer;
            begin
                Dummy := 3;
            end;
        }

        // A procedure of the table called on Rec from the OnBeforeValidate and OnAfterValidate triggers of a table extension.
        modify(ExtT)
        {
            trigger OnBeforeValidate()
            begin
                Rec.ReadX();
            end;

            trigger OnAfterValidate()
            begin
                Rec.ReadX();
            end;
        }

        // The same on another record variable of the table.
        modify(ExtOther)
        {
            trigger OnAfterValidate()
            var
                Other: Record "NVX Row";
            begin
                Other := Rec;
                Other.ReadX();
            end;
        }

        modify(ExtV)
        {
            trigger OnBeforeValidate()
            var
                Dummy: Integer;
            begin
                Dummy := 4;
            end;

            trigger OnAfterValidate()
            var
                Dummy: Integer;
            begin
                Dummy := 5;
            end;
        }

        modify(Guarded)
        {
            trigger OnBeforeValidate()
            var
                Dummy: Integer;
            begin
                Dummy := 1;
            end;

            trigger OnAfterValidate()
            var
                Dummy: Integer;
            begin
                Dummy := 2;
            end;
        }
    }
}

tableextension 56356 "NVX Row Ext 2" extends "NVX Row"
{
    fields
    {
        modify(Dual)
        {
            trigger OnAfterValidate()
            var
                Dummy: Integer;
            begin
                Dummy := 6;
            end;
        }
    }
}

codeunit 56352 "NVX Log"
{
    SingleInstance = true;

    var
        Lines: Text;

    procedure Put(Line: Text)
    begin
        if Lines <> '' then
            Lines += ' ## ';
        Lines += Line;
    end;

    procedure Take() Result: Text
    begin
        Result := Lines;
        Lines := '';
    end;

    procedure Fmt(R: Record "NVX Row"): Text
    begin
        exit(R."Code" + '/' + R.Val + '/' + R.Name + '/' + R.Trig + '/' + R.Guarded + '/' + R.OnlyRec + '/' + R.Two + '/' + R.Series + '/' + R.Pre + '/' + R.Man + '/' + R.Help + '/' + R.Chg + '/' + R.Own + '/' + R.ExtPlain + '/' + R.ExtTrig + '/' + R.ExtSingle + '/' + R.StoreW);
    end;

    procedure View(var R: Record "NVX Row"): Text
    begin
        exit('[' + R.GetFilters() + '] k=' + R.CurrentKey() + ' asc=' + Format(R.Ascending()) + ' mo=' + Format(R.MarkedOnly()) + ' mk=' + Format(R.Mark()) + ' n=' + Format(R.Count()) + ' ' + R."Code" + '/' + R.Val + '/' + R.Name);
    end;
}

// (var Rec; var xRec; CurrFieldNo) in a codeunit that is not SingleInstance: the pinned form.
codeunit 56353 "NVX Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'Name', false, false)]
    local procedure AfterName(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.View(xRec) + ' | ' + Log.View(Rec));
        Rec.ReadXView();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'NestOne', false, false)]
    local procedure AfterNestOne(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'NestFive', false, false)]
    local procedure AfterNestFive(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'Trig', false, false)]
    local procedure AfterTrig(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'Code', false, false)]
    local procedure AfterCode(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'Guarded', false, false)]
    local procedure AfterGuarded(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'ExtPlain', false, false)]
    local procedure AfterExtPlain(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

    // The called procedure names no xRec (PlainP) or stores it (StoreP): the mark is for the store only.
    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'PlainP', false, false)]
    local procedure AfterPlainP(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.PlainProc();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'StoreP', false, false)]
    local procedure AfterStoreP(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.StoreXProc();
        Log.Put('S ' + Log.Fmt(xRec));
    end;

    // A store of the whole record (`xRec := Rec`): the subscriber reads the stored record afterwards, StoreW being the one field
    // that differs between Rec and the before-image (cells H1_*_RC, _NM and _VW of corpus PR 2401).
    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'StoreW', false, false)]
    local procedure AfterStoreW(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.StoreWholeXProc();
        Log.Put('S ' + Log.Fmt(xRec));
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'ExtTrig', false, false)]
    local procedure AfterExtTrig(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnBeforeValidateEvent', 'Pre', false, false)]
    local procedure BeforePre(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'Chg', false, false)]
    local procedure AfterChg(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Rec.Val := 'changed';
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'Own', false, false)]
    local procedure AfterOwn(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'Help', false, false)]
    local procedure AfterHelp(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    begin
        Helper(Rec, xRec);
    end;

    local procedure Helper(var Rec: Record "NVX Row"; var xRec: Record "NVX Row")
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

    // (var Rec) alone.
    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'OnlyRec', false, false)]
    local procedure AfterOnlyRec(var Rec: Record "NVX Row")
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

    // (var Rec; var xRec) without CurrFieldNo, not SingleInstance.
    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'Two', false, false)]
    local procedure AfterTwo(var Rec: Record "NVX Row"; var xRec: Record "NVX Row")
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

}

codeunit 56354 "NVX Subs Single"
{
    SingleInstance = true;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'Series', false, false)]
    local procedure AfterSeries(var Rec: Record "NVX Row"; var xRec: Record "NVX Row")
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'ExtSingle', false, false)]
    local procedure AfterExtSingle(var Rec: Record "NVX Row"; var xRec: Record "NVX Row")
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;

    // The pinned field, a SingleInstance subscriber of (var Rec; var xRec; CurrFieldNo).
    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'TrigSingle', false, false)]
    local procedure AfterTrigSingle(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;
}

codeunit 56355 "NVX Subs Manual"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'Man', false, false)]
    local procedure AfterMan(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.Fmt(xRec) + ' | ' + Log.Fmt(Rec));
        Rec.ReadX();
    end;
}

codeunit 56370 "NVX Util"
{
    var
        Log: Codeunit "NVX Log";

    procedure Seed(var R: Record "NVX Row")
    var
        Row: Record "NVX Row";
    begin
        Row.DeleteAll();
        Log.Take();
        R.Reset();
        Add('A', 'a');
        Add('B', 'b');
        Add('C', 'a');
    end;

    procedure Add(Code: Code[20]; Val: Code[20])
    var
        Row: Record "NVX Row";
    begin
        Row."Code" := Code;
        Row.Val := Val;
        Row.Name := 'n0';
        Row.Insert();
    end;

    procedure SameXRec(Before: Record "NVX Row"; R: Record "NVX Row")
    var
        Line: Text;
    begin
        Line := Log.Fmt(Before) + ' | ' + Log.Fmt(R);
        Check('A ' + Line + ' ## X ' + Line);
    end;

    procedure Check(Expected: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Expected then
            Error('expected [%1] got [%2]', Expected, Got);
    end;

    procedure SeedTemp(var T: Record "NVX Row" temporary)
    begin
        Log.Take();
        T.Init();
        T."Code" := 'A';
        T.Val := 'a';
        T.Name := 'n0';
        T.Insert();
        T."Code" := 'B';
        T.Val := 'b';
        T.Insert();
        T."Code" := 'C';
        T.Val := 'a';
        T.Insert();
        T.Get('A');
    end;

    procedure CheckTemp(RecView: Text)
    begin
        Check('A [] k=Code asc=Yes mo=No mk=No n=3 A/A/n0 | ' + RecView + ' A/A/n ## X [] k=Code asc=Yes mo=No mk=No n=3 A/A/n0 | ' + RecView + ' A/A/n');
    end;
}

// Subscribers that read the view of xRec and of Rec: B before, A after.
codeunit 56357 "NVX Subs View"
{
    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnBeforeValidateEvent', 'BefTmp', false, false)]
    local procedure BeforeBefTmp(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('B ' + Log.View(xRec) + ' | ' + Log.View(Rec));
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'Dec', false, false)]
    local procedure AfterDec(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.View(xRec) + ' | ' + Log.View(Rec));
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'Dur', false, false)]
    local procedure AfterDur(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.View(xRec) + ' | ' + Log.View(Rec));
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'ExtV', false, false)]
    local procedure AfterExtV(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.View(xRec) + ' | ' + Log.View(Rec));
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'Dual', false, false)]
    local procedure AfterDual(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.View(xRec) + ' | ' + Log.View(Rec));
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'Cnt', false, false)]
    local procedure AfterCnt(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.View(xRec) + ' | ' + Log.View(Rec));
    end;

    // A subscriber that takes Rec and xRec by value: not measured on a temporary record.
    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'ByVal', false, false)]
    local procedure AfterByVal(Rec: Record "NVX Row"; xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.View(xRec) + ' | ' + Log.View(Rec));
    end;

    // A subscriber that changes the view of xRec before a second subscriber reads it (temporary: the second one sees it).
    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnBeforeValidateEvent', 'XChg', false, false)]
    local procedure BeforeXChg(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    begin
        xRec.SetRange(Val, 'b');
    end;

    [EventSubscriber(ObjectType::Table, Database::"NVX Row", 'OnAfterValidateEvent', 'XChg', false, false)]
    local procedure AfterXChg(var Rec: Record "NVX Row"; var xRec: Record "NVX Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NVX Log";
    begin
        Log.Put('A ' + Log.View(xRec) + ' | ' + Log.View(Rec));
    end;
}
