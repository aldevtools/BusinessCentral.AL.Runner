// Which record a report hands by value to its own procedure (source), and on which instance it calls it (al-runner 12371).
// Each test runs every state over one source and one instance and reports each state whose copy is not the fresh view.
table 50140 "MXS Head"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Kind"; Integer) { }
        field(3; "Customer No."; Code[20]) { }
        field(4; "Note"; Text[30]) { }
        field(5; "Entries"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("MXS Line" where("Head No." = field("No.")));
        }
        field(7; "Day Filter"; Date)
        {
            FieldClass = FlowFilter;
        }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(ByKind; Kind, "No.") { }
    }
}

table 50141 "MXS Line"
{
    fields
    {
        field(1; "Head No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
    }
    keys
    {
        key(PK; "Head No.", "Line No.") { Clustered = true; }
    }
}

codeunit 50142 "MXS Log"
{
    SingleInstance = true;

    var
        SourceName: Text;
        StateName: Text;
        OtherInstance: Boolean;
        Result: Text;

    procedure Use(NewSource: Text; NewOther: Boolean; NewState: Text)
    begin
        SourceName := NewSource;
        OtherInstance := NewOther;
        StateName := NewState;
        Result := '';
    end;

    procedure Source(): Text
    begin
        exit(SourceName);
    end;

    procedure State(): Text
    begin
        exit(StateName);
    end;

    procedure Other(): Boolean
    begin
        exit(OtherInstance);
    end;

    procedure Set(Value: Text)
    begin
        Result += Value;
    end;

    procedure Take(): Text
    begin
        exit(Result);
    end;
}

codeunit 50143 "MXS State"
{
    // The state under test, and the row the record stands on when Fetch is set.
    procedure Apply(var Target: Record "MXS Head"; Which: Text; Fetch: Boolean)
    var
        Log: Codeunit "MXS Log";
    begin
        case Which of
            'g3':
                begin
                    Target.FilterGroup(3);
                    Target.SetRange("Customer No.", 'C1');
                    Target.FilterGroup(0);
                end;
            'gm1':
                begin
                    Target.FilterGroup(-1);
                    Target.SetRange(Kind, 1);
                    Target.SetRange("Customer No.", 'C1');
                    Target.FilterGroup(0);
                end;
            'setasc':
                Target.SetAscending("No.", false);
            'ascfalse':
                Target.Ascending(false);
            'flowfilter':
                Target.SetRange("Day Filter", DMY2Date(1, 1, 2026));
            'adhoc':
                Target.SetCurrentKey("Customer No.");
            'autocalc':
                Target.SetAutoCalcFields(Entries);
            'loadbefore', 'loadfresh':
                Target.SetLoadFields("Customer No.");
            'iso-default', 'iso-rc', 'iso-ru', 'iso-rr', 'iso-ul':
                begin
                    Target.SetRange("Customer No.", 'C1');
                    Level(Target, Which);
                end;
            'iso-nofilter':
                Level(Target, 'iso-ul');
        end;
        if Fetch then begin
            // 'loadfresh' reads past the data cache, so the read brings only the fields asked for.
            if Which = 'loadfresh' then
                SelectLatestVersion();
            Target.Get('A');
            // What the source itself holds, to tell it from what its copy holds.
            if not Target.AreFieldsLoaded(Note) then
                Log.Set('src-partial ');
        end;
        if Which = 'loadafter' then
            Target.SetLoadFields("Customer No.");
    end;

    local procedure Level(var Target: Record "MXS Head"; Which: Text)
    begin
        case Which of
            'iso-default':
                Target.ReadIsolation := IsolationLevel::Default;
            'iso-rc':
                Target.ReadIsolation := IsolationLevel::ReadCommitted;
            'iso-ru':
                Target.ReadIsolation := IsolationLevel::ReadUncommitted;
            'iso-rr':
                Target.ReadIsolation := IsolationLevel::RepeatableRead;
            'iso-ul':
                Target.ReadIsolation := IsolationLevel::UpdLock;
        end;
    end;

    // Everything the callee sees of its copy: the record itself, its FieldRefs, and a second record SetTable fills.
    procedure Look(var Copy: Record "MXS Head"): Text
    var
        Filled: Record "MXS Head";
        Source: RecordRef;
        Seen: Text;
        Group: Integer;
        Level: IsolationLevel;
    begin
        Group := Copy.FilterGroup();
        Level := Copy.ReadIsolation();
        Seen := StrSubstNo('grp=%1 key=%2 asc=%3 mo=%4 iso=%5 ', Group, Copy.CurrentKey(), Copy.Ascending(), Copy.MarkedOnly(), Level);
        Seen += StrSubstNo('loaded=%1 no=%2 ent=%3 ', Copy.AreFieldsLoaded(Note), Copy."No.", Copy.Entries);
        Copy.FilterGroup(-1);
        Seen += StrSubstNo('g-1={%1}', Copy.GetFilters());
        Copy.FilterGroup(0);
        Seen += StrSubstNo('g0={%1}', Copy.GetFilters());
        Copy.FilterGroup(2);
        Seen += StrSubstNo('g2={%1}', Copy.GetFilters());
        Copy.FilterGroup(3);
        Seen += StrSubstNo('g3={%1}', Copy.GetFilters());
        Copy.FilterGroup(4);
        Seen += StrSubstNo('g4={%1}', Copy.GetFilters());
        Copy.FilterGroup(Group);
        Seen += StrSubstNo(' n=%1', Copy.Count());
        Source.GetTable(Copy);
        Seen += StrSubstNo(' ref={%1|%2|%3|%4}', Source.Field(2).GetFilter(), Source.Field(3).GetFilter(), Source.Field(5).GetFilter(), Source.Field(7).GetFilter());
        Source.SetTable(Filled);
        Seen += StrSubstNo(' set={%1} key=%2 asc=%3 n=%4', Filled.GetFilters(), Filled.CurrentKey(), Filled.Ascending(), Filled.Count());
        exit(Seen);
    end;
}

report 50144 "MXS Run"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Header; "MXS Head")
        {
            DataItemTableView = where(Kind = const(1));

            trigger OnPreDataItem()
            var
                Log: Codeunit "MXS Log";
                States: Codeunit "MXS State";
            begin
                if (Log.Source() in ['item', 'itemvar']) and (Log.State() <> 'loadafter') then
                    States.Apply(Header, Log.State(), false);
            end;

            trigger OnAfterGetRecord()
            var
                Mine: Record "MXS Head";
                Log: Codeunit "MXS Log";
                States: Codeunit "MXS State";
            begin
                if (Log.Source() in ['item', 'itemvar']) and (Log.State() = 'loadafter') then
                    States.Apply(Header, Log.State(), false);
                case Log.Source() of
                    'item':
                        if Log.Other() then
                            Second.ByValue(Header)
                        else
                            ByValue(Header);
                    'itemvar':
                        HandVar(Header);
                    'local':
                        begin
                            States.Apply(Mine, Log.State(), true);
                            if Log.Other() then
                                Second.ByValue(Mine)
                            else
                                ByValue(Mine);
                        end;
                    'global':
                        begin
                            States.Apply(Kept, Log.State(), true);
                            if Log.Other() then
                                Second.ByValue(Kept)
                            else
                                ByValue(Kept);
                        end;
                    'varparam':
                        begin
                            States.Apply(Mine, Log.State(), true);
                            HandVar(Mine);
                        end;
                    'valparam':
                        begin
                            Mine.Get('A');
                            HandValue(Mine);
                        end;
                    'return':
                        if Log.Other() then
                            Second.ByValue(Make())
                        else
                            ByValue(Make());
                end;
            end;
        }
    }

    var
        Kept: Record "MXS Head";
        Second: Report "MXS Run";

    local procedure HandVar(var Target: Record "MXS Head")
    var
        Log: Codeunit "MXS Log";
    begin
        if Log.Other() then
            Second.ByValue(Target)
        else
            ByValue(Target);
    end;

    local procedure HandValue(Target: Record "MXS Head")
    var
        Log: Codeunit "MXS Log";
        States: Codeunit "MXS State";
    begin
        States.Apply(Target, Log.State(), true);
        if Log.Other() then
            Second.ByValue(Target)
        else
            ByValue(Target);
    end;

    local procedure Make(): Record "MXS Head"
    var
        Made: Record "MXS Head";
        Log: Codeunit "MXS Log";
        States: Codeunit "MXS State";
    begin
        States.Apply(Made, Log.State(), true);
        exit(Made);
    end;

    // A Get after SetLoadFields of a row the session read before: only what AreFieldsLoaded says on both sides.
    procedure ReadCached()
    var
        Mine: Record "MXS Head";
        Log: Codeunit "MXS Log";
        Before: Record "MXS Head";
    begin
        Before.Get('A');
        Mine.SetLoadFields("Customer No.");
        Mine.Get('A');
        Log.Set(StrSubstNo('src=%1 ', Mine.AreFieldsLoaded(Note)));
        TellLoaded(Mine);
    end;

    local procedure TellLoaded(Rec: Record "MXS Head")
    var
        Log: Codeunit "MXS Log";
    begin
        Log.Set(StrSubstNo('copy=%1', Rec.AreFieldsLoaded(Note)));
    end;

    procedure ByValue(Rec: Record "MXS Head")
    var
        Log: Codeunit "MXS Log";
        States: Codeunit "MXS State";
    begin
        Log.Set(States.Look(Rec));
    end;
}

codeunit 50145 "MXS Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Head: Record "MXS Head";
        Line: Record "MXS Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head.Init();
        Head."No." := 'A';
        Head.Kind := 1;
        Head."Customer No." := 'C1';
        Head.Note := 'first';
        Head.Insert();
        Head."No." := 'B';
        Head.Kind := 2;
        Head."Customer No." := 'C2';
        Head.Insert();
        Line."Head No." := 'A';
        Line."Line No." := 1;
        Line.Insert();
        Line."Line No." := 2;
        Line.Insert();
    end;

    // The view of a fresh record; a SetAutoCalcFields keeps its value and a read that left fields out keeps them out.
    // The data item's row is read partially with SetLoadFields; a Get of a row the test cached loads every field.
    local procedure Fresh(Source: Text; Which: Text): Text
    var
        Loaded: Text;
        Entries: Integer;
        Partial: Text;
    begin
        Loaded := 'Yes';
        if (Which = 'loadfresh') or ((Which = 'loadbefore') and (Source in ['item', 'itemvar'])) then
            Loaded := 'No';
        if Which = 'autocalc' then
            Entries := 2;
        if (Which = 'loadfresh') and not (Source in ['item', 'itemvar', 'codeunit']) then
            Partial := 'src-partial ';
        exit(Partial + StrSubstNo('grp=0 key=No. asc=Yes mo=No iso=Default loaded=%1 no=A ent=%2 ', Loaded, Entries) +
          'g-1={}g0={}g2={}g3={}g4={} n=2 ref={|||} set={} key=No. asc=Yes n=2');
    end;

    local procedure Check(Source: Text; Other: Boolean; States: Text)
    var
        Log: Codeunit "MXS Log";
        Differs: Text;
        Which: Text;
    begin
        Seed();
        foreach Which in States.Split(',') do begin
            Log.Use(Source, Other, Which);
            Report.RunModal(Report::"MXS Run", false);
            if Log.Take() <> Fresh(Source, Which) then
                Differs += StrSubstNo(' [%1: %2]', Which, Log.Take());
        end;
        Log.Use('', false, '');
        if Differs <> '' then
            Error('DIFFERS%1', Differs);
    end;

    // The states the report's own call is served with today; the data item's record has its where() on top.
    local procedure ItemStates(): Text
    begin
        exit('plain,g3,gm1,setasc,ascfalse,flowfilter,adhoc,loadbefore,loadafter,iso-default,iso-rc,iso-ru,iso-rr,iso-ul');
    end;

    local procedure RecordStates(): Text
    begin
        // 'loadbefore' of a record the report read itself is the CachedRead tests' question: the Get loads every field.
        exit(ItemStates().Replace(',loadbefore', '') + ',autocalc,loadfresh');
    end;

    // A by-value parameter holds the row in full before the Get, so 'loadfresh' asks about its source, not its copy.
    local procedure ValueStates(): Text
    begin
        exit(RecordStates().Replace(',loadfresh', ''));
    end;

    [Test]
    procedure Item_Own()
    begin
        Check('item', false, ItemStates());
    end;

    [Test]
    procedure Item_Other()
    begin
        Check('item', true, ItemStates());
    end;

    [Test]
    procedure ItemThroughVar_Own()
    begin
        Check('itemvar', false, ItemStates());
    end;

    [Test]
    procedure ItemThroughVar_Other()
    begin
        Check('itemvar', true, ItemStates());
    end;

    [Test]
    procedure Local_Own()
    begin
        Check('local', false, RecordStates());
    end;

    [Test]
    procedure Local_Other()
    begin
        Check('local', true, RecordStates());
    end;

    [Test]
    procedure Global_Own()
    begin
        Check('global', false, RecordStates());
    end;

    [Test]
    procedure Global_Other()
    begin
        Check('global', true, RecordStates());
    end;

    [Test]
    procedure VarParameter_Own()
    begin
        Check('varparam', false, RecordStates());
    end;

    [Test]
    procedure VarParameter_Other()
    begin
        Check('varparam', true, RecordStates());
    end;

    [Test]
    procedure ValueParameter_Own()
    begin
        Check('valparam', false, ValueStates());
    end;

    [Test]
    procedure ValueParameter_Other()
    begin
        Check('valparam', true, ValueStates());
    end;

    [Test]
    procedure Returned_Own()
    begin
        Check('return', false, RecordStates());
    end;

    [Test]
    procedure Returned_Other()
    begin
        Check('return', true, RecordStates());
    end;

    [Test]
    procedure Item_AutoCalcWithWhere()
    begin
        Check('item', false, 'autocalc');
    end;

    [Test]
    procedure LevelWithoutFilter_Local()
    begin
        Check('local', false, 'iso-nofilter');
    end;

    [Test]
    procedure LevelWithoutFilter_Global_Other()
    begin
        Check('global', true, 'iso-nofilter');
    end;

    [Test]
    procedure ReportVariableOfACodeunit_Plain()
    begin
        CheckCodeunit('plain');
    end;

    [Test]
    procedure ReportVariableOfACodeunit_GroupThree()
    begin
        CheckCodeunit('g3');
    end;

    [Test]
    procedure ReportVariableOfACodeunit_SetAscending()
    begin
        CheckCodeunit('setasc');
    end;

    local procedure CheckCodeunit(Which: Text)
    var
        Head: Record "MXS Head";
        Log: Codeunit "MXS Log";
        States: Codeunit "MXS State";
        Target: Report "MXS Run";
    begin
        Seed();
        States.Apply(Head, Which, true);
        Log.Use('', false, Which);
        Target.ByValue(Head);
        if Log.Take() <> Fresh('codeunit', Which) then
            Error('DIFFERS [%1: %2]', Which, Log.Take());
    end;
}

// What AreFieldsLoaded says of a copy of a row the session read in full before: main's answer, not this change's.
codeunit 50146 "MXS Cached Read Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Head: Record "MXS Head";
    begin
        Head.DeleteAll();
        Head.Init();
        Head."No." := 'A';
        Head.Note := 'first';
        Head.Insert();
    end;

    [Test]
    procedure CachedRead_ReportOwnProcedure()
    var
        Log: Codeunit "MXS Log";
        Target: Report "MXS Run";
    begin
        Seed();
        Log.Use('', false, '');
        Target.ReadCached();
        if Log.Take() <> 'src=Yes copy=Yes' then
            Error('DIFFERS [%1]', Log.Take());
    end;

    [Test]
    procedure CachedRead_CodeunitProcedure()
    var
        Mine: Record "MXS Head";
        Before: Record "MXS Head";
        Log: Codeunit "MXS Log";
    begin
        Seed();
        Log.Use('', false, '');
        Before.Get('A');
        Mine.SetLoadFields("Customer No.");
        Mine.Get('A');
        Log.Set(StrSubstNo('src=%1 ', Mine.AreFieldsLoaded(Note)));
        TellLoaded(Mine);
        if Log.Take() <> 'src=Yes copy=Yes' then
            Error('DIFFERS [%1]', Log.Take());
    end;

    local procedure TellLoaded(Rec: Record "MXS Head")
    var
        Log: Codeunit "MXS Log";
    begin
        Log.Set(StrSubstNo('copy=%1', Rec.AreFieldsLoaded(Note)));
    end;
}
