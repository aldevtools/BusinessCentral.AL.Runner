// Neighbors of the xRec view to Rec rule (corpus:"XNV Tests", record/validate/XRecNestedValidateShapes.al: xRec.SetRange and
// xRec.MarkedOnly(true) in a table's field trigger show on Rec). The trigger of "Item No." validates Mode; the trigger of Mode
// does what the mode text of "XVR Cfg" says to xRec. After the nested Validate the outer trigger logs Rec's own filters and
// marked-only state; the test then logs the caller's record the same way.
table 50200 "XVR Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Mode; Option)
        {
            OptionMembers = Purchase,Production;

            trigger OnValidate()
            var
                Cfg: Codeunit "XVR Cfg";
                Other: Record "XVR Line";
            begin
                case Cfg.Get() of
                    'range':
                        xRec.SetRange(Series, 'F');
                    'marked':
                        xRec.MarkedOnly(true);
                    'marked-false':
                        xRec.MarkedOnly(false);
                    'setfilter':
                        xRec.SetFilter(Series, 'F*');
                    'two-ranges':
                        begin
                            xRec.SetRange(Series, 'F');
                            xRec.SetRange("Item No.", 'X');
                        end;
                    'range-on-other':
                        begin
                            Other := Rec;
                            Other.Validate(Grade, 1);
                        end;
                    'rec-touched':
                        xRec.SetRange(Series, 'F');
                end;
            end;
        }
        field(3; Series; Code[20]) { }
        field(4; "Item No."; Code[20])
        {
            trigger OnValidate()
            var
                Cfg: Codeunit "XVR Cfg";
            begin
                if Cfg.Get() = 'rec-touched' then
                    SetRange(Series, 'R');
                if Cfg.Get() <> '' then
                    Validate(Mode, Mode::Production);
                Cfg.Add('I rec=' + GetFilters() + '|' + Format(MarkedOnly()) + ' x=' + xRec.GetFilters() + '|' + Format(xRec.MarkedOnly()));
            end;
        }
        field(5; Grade; Integer)
        {
            trigger OnValidate()
            var
                Cfg: Codeunit "XVR Cfg";
            begin
                if Cfg.Get() = 'range-on-other' then
                    xRec.SetRange(Series, 'F');
            end;
        }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Cfg: Codeunit "XVR Cfg";
    begin
        if Cfg.Get() = 'on-insert' then
            xRec.SetRange(Series, 'F');
        Cfg.Add('Ins rec=' + GetFilters());
    end;
}

codeunit 50201 "XVR Cfg"
{
    SingleInstance = true;

    var
        Mode: Text;
        Log: Text;

    procedure Set(NewMode: Text)
    begin
        Mode := NewMode;
        Log := '';
    end;

    procedure Get(): Text
    begin
        exit(Mode);
    end;

    procedure Add(Entry: Text)
    begin
        Log += Entry + ';';
    end;

    procedure Taken(): Text
    begin
        exit(Log);
    end;
}

codeunit 50202 "XVR Tests"
{
    Subtype = Test;

    var
        Cfg: Codeunit "XVR Cfg";

    // The measured nest: xRec.SetRange in the nested trigger shows on Rec in the outer trigger and on the caller's record.
    [Test]
    procedure Range_Measured()
    begin
        Run('range', 'I rec=Series: F|No x=Series: F|No;', 'Series: F|No');
    end;

    [Test]
    procedure MarkedOnlyTrue_Measured()
    begin
        Run('marked', 'I rec=Marked: Yes|Yes x=Marked: Yes|Yes;', 'Marked: Yes|Yes');
    end;

    // MarkedOnly(false) is no view change the cells measure: main's result.
    [Test]
    procedure MarkedOnlyFalse_KeepsMain()
    begin
        Run('marked-false', 'I rec=|No x=|No;', '|No');
    end;

    // SetFilter is not SetRange: main's result.
    [Test]
    procedure SetFilter_KeepsMain()
    begin
        Run('setfilter', 'I rec=|No x=Series: F*|No;', '|No');
    end;

    // A second range on xRec after the first: xRec's filters are Rec's, so both should show; only the first does (the rule serves
    // one range; the test fails on main and on head).
    [Test]
    procedure TwoRanges_SecondKeepsMain()
    begin
        Run('two-ranges', 'I rec=Series: F, Item No.: X|No x=Series: F, Item No.: X|No;', 'Series: F, Item No.: X|No');
    end;

    // Rec already carries a filter when xRec's range is set: main's result.
    [Test]
    procedure RecTouchedBefore_KeepsMain()
    begin
        Run('rec-touched', 'I rec=Series: R|No x=Series: F|No;', 'Series: R|No');
    end;

    // The xRec of a Validate on another record variable is that variable's own: its range does not reach this Rec.
    [Test]
    procedure RangeOnOtherVariable_KeepsMain()
    begin
        Run('range-on-other', 'I rec=|No x=|No;', '|No');
    end;

    // xRec.SetRange in OnInsert, no Validate running: main's result.
    [Test]
    procedure RangeInOnInsert_KeepsMain()
    var
        Line: Record "XVR Line";
    begin
        Line.DeleteAll();
        Cfg.Set('on-insert');
        Line.Init();
        Line."Line No." := 1;
        Line.Insert(true);
        if Cfg.Taken() <> 'Ins rec=;' then
            Error('insert log %1', Cfg.Taken());
    end;

    local procedure Run(CfgMode: Text; ExpectedLog: Text; ExpectedCaller: Text)
    var
        Line: Record "XVR Line";
    begin
        Line.DeleteAll();
        Line.Init();
        Line."Line No." := 1;
        Line.Series := 'OLD';
        Line."Item No." := 'I1';
        Line.Insert(false);
        Line.Series := 'NEW';
        Cfg.Set(CfgMode);
        Line.Validate("Item No.", 'I2');
        if Cfg.Taken() <> ExpectedLog then
            Error('outer trigger log %1', Cfg.Taken());
        if Line.GetFilters() + '|' + Format(Line.MarkedOnly()) <> ExpectedCaller then
            Error('caller record %1', Line.GetFilters() + '|' + Format(Line.MarkedOnly()));
    end;
}
