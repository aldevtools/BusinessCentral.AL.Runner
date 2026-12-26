// The measured cells of corpus PR 2583 for pages, reports and XmlPorts over a set of filter group 1 another variable wrote
// (the expected value is BC 28.5's), and the shapes that keep main's answer (`_KeepsMain`, review round 6 of runner PR 11262).
table 97970 "G1C Row" { fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } field(3; Dec; Decimal) { } field(4; Tm; Time) { } } keys { key(PK; Id) { Clustered = true; } } }
table 97971 "G1C Blob" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { } } }

codeunit 97972 "G1C Set"
{
    SingleInstance = true;
    var Seen: Text; Calls: Integer; Holder: Record "G1C Row";

    // The one variable that wrote the set changes it again.
    procedure Hold(What: Text)
    begin
        Holder.FilterGroup(1);
        case What of
            'flag': Holder.SetRange(Flag, true);
            'dec3': begin Holder.SetRange(Flag); Holder.SetRange(Dec, 3); end;
            'time': begin Holder.SetRange(Flag); Holder.SetRange(Tm, 0T); end;
        end;
        Holder.FilterGroup(0);
    end;

    procedure Add(T: Text) begin Seen += T + ' '; end;
    procedure First(): Boolean begin Calls += 1; exit(Calls = 1); end;
    procedure Show()
    begin
        Error('saw %1', Seen);
    end;

    procedure Is(Expected: Text)
    begin
        if Seen <> Expected + ' ' then Error('saw "%1"', Seen);
    end;

    procedure Acts(List: Text)
    var R: Record "G1C Row"; Part: Text;
    begin
        foreach Part in List.Split(',') do begin
            R.FilterGroup(1);
            case Part of
                'flag': R.SetRange(Flag, true);
                'unflag': R.SetRange(Flag);
                'dec35': R.SetRange(Dec, 3, 5);
            end;
            R.FilterGroup(0);
        end;
    end;
}

page 97973 "G1C List"
{
    PageType = List;
    SourceTable = "G1C Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } } } }
}

page 97974 "G1C Card"
{
    PageType = Card;
    SourceTable = "G1C Row";
    layout { area(Content) { field(Id; Rec.Id) { } } }
}

page 97989 "G1C Sheet"
{
    PageType = Worksheet;
    SourceTable = "G1C Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } } } }
}

report 97975 "G1C Rep"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset
    {
        dataitem(Rows; "G1C Row")
        {
            trigger OnAfterGetRecord()
            var S: Codeunit "G1C Set";
            begin
                S.Add(Format(Rows.Id));
                if S.First() then begin S.Acts(InRow); S.Hold(InRow); end;
            end;
        }
    }

    var InRow: Text;
    procedure Change(List: Text) begin InRow := List; end;
}

xmlport 97976 "G1C Port"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Rows; "G1C Row")
            {
                fieldelement(Id; Rows.Id) { }
                trigger OnAfterGetRecord()
                var S: Codeunit "G1C Set";
                begin
                    S.Add(Format(Rows.Id));
                    if S.First() then S.Acts('dec35,unflag');
                end;
            }
        }
    }
}

xmlport 97977 "G1C Xml Once"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Rows; "G1C Row")
            {
                MaxOccurs = Once;
                fieldelement(Id; Rows.Id) { }
                trigger OnAfterGetRecord()
                var S: Codeunit "G1C Set";
                begin
                    S.Add('row' + Format(Rows.Id));
                    if S.First() then S.Acts(InRow);
                end;
            }
        }
    }
    trigger OnPostXmlPort()
    var S: Codeunit "G1C Set";
    begin
        S.Add('post' + Format(Rows.Id));
    end;

    var InRow: Text;
    procedure Change(List: Text) begin InRow := List; end;
}

xmlport 97978 "G1C Text Once"
{
    Direction = Export;
    UseRequestPage = false;
    Format = VariableText;
    schema
    {
        textelement(Root)
        {
            tableelement(Rows; "G1C Row")
            {
                MaxOccurs = Once;
                fieldelement(Id; Rows.Id) { }
                trigger OnAfterGetRecord()
                var S: Codeunit "G1C Set";
                begin
                    S.Add('row' + Format(Rows.Id));
                    if S.First() then S.Acts(InRow);
                end;
            }
        }
    }
    trigger OnPostXmlPort()
    var S: Codeunit "G1C Set";
    begin
        S.Add('post' + Format(Rows.Id));
    end;

    var InRow: Text;
    procedure Change(List: Text) begin InRow := List; end;
}

codeunit 97979 "G1C 1"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert();
        end;
        Commit();
    end;

    local procedure Start(Before: Text)
    var S: Codeunit "G1C Set";
    begin
        Seed();
        S.Acts(Before);
    end;

    local procedure Saw(Expected: Text)
    var S: Codeunit "G1C Set";
    begin
        S.Is(Expected);
    end;

    [Test] [HandlerFunctions('ListH')]
    procedure List_View_Live()
    var V: Page "G1C List"; R: Record "G1C Row";
    begin
        Start('flag'); V.SetTableView(R); V.RunModal(); Saw('2');
    end;

    [ModalPageHandler]
    procedure ListH(var P: TestPage "G1C List")
    var S: Codeunit "G1C Set";
    begin
        S.Add(Format(P.Id.AsInteger()));
    end;
}

codeunit 97980 "G1C 2"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert();
        end;
        Commit();
    end;

    local procedure Start(Before: Text)
    var S: Codeunit "G1C Set";
    begin
        Seed();
        S.Acts(Before);
    end;

    local procedure Saw(Expected: Text)
    var S: Codeunit "G1C Set";
    begin
        S.Is(Expected);
    end;

    [Test] [HandlerFunctions('ListH')]
    procedure List_View_Back()
    var V: Page "G1C List"; R: Record "G1C Row"; S: Codeunit "G1C Set";
    begin
        Start('flag'); V.SetTableView(R); S.Acts('unflag'); V.RunModal(); Saw('1');
    end;

    [ModalPageHandler]
    procedure ListH(var P: TestPage "G1C List")
    var S: Codeunit "G1C Set";
    begin
        S.Add(Format(P.Id.AsInteger()));
    end;
}

codeunit 97981 "G1C 3"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert();
        end;
        Commit();
    end;

    local procedure Start(Before: Text)
    var S: Codeunit "G1C Set";
    begin
        Seed();
        S.Acts(Before);
    end;

    local procedure Saw(Expected: Text)
    var S: Codeunit "G1C Set";
    begin
        S.Is(Expected);
    end;

    [Test] [HandlerFunctions('CardH')]
    procedure Card_Set3_Live()
    var V: Page "G1C Card"; R: Record "G1C Row";
    begin
        Start('flag'); R.Get(3); V.SetRecord(R); V.RunModal(); Saw('4');
    end;

    [ModalPageHandler]
    procedure CardH(var P: TestPage "G1C Card")
    var S: Codeunit "G1C Set";
    begin
        S.Add(Format(P.Id.AsInteger()));
    end;
}

codeunit 97982 "G1C 4"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert();
        end;
        Commit();
    end;

    local procedure Start(Before: Text)
    var S: Codeunit "G1C Set";
    begin
        Seed();
        S.Acts(Before);
    end;

    local procedure Saw(Expected: Text)
    var S: Codeunit "G1C Set";
    begin
        S.Is(Expected);
    end;

    [Test] [HandlerFunctions('ListH')]
    procedure List_Run3_Live()
    var R: Record "G1C Row";
    begin
        Start('flag'); R.Get(3); Page.RunModal(Page::"G1C List", R); Saw('4');
    end;

    [ModalPageHandler]
    procedure ListH(var P: TestPage "G1C List")
    var S: Codeunit "G1C Set";
    begin
        S.Add(Format(P.Id.AsInteger()));
    end;
}

codeunit 97983 "G1C 5"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert();
        end;
        Commit();
    end;

    local procedure Start(Before: Text)
    var S: Codeunit "G1C Set";
    begin
        Seed();
        S.Acts(Before);
    end;

    local procedure Saw(Expected: Text)
    var S: Codeunit "G1C Set";
    begin
        S.Is(Expected);
    end;

    [Test] [HandlerFunctions('WalkH')]
    procedure PgRun_A_Live_None_Back()
    var R: Record "G1C Row";
    begin
        Start('flag'); Page.Run(Page::"G1C List", R); Saw('2 4 0');
    end;

    [PageHandler]
    procedure WalkH(var P: TestPage "G1C List")
    var S: Codeunit "G1C Set"; Rounds: Integer;
    begin
        if P.First() then
            repeat
                Rounds += 1;
                S.Add(Format(P.Id.AsInteger()));
            until not P.Next() or (Rounds > 9);
    end;
}

codeunit 97984 "G1C 6"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert();
        end;
        Commit();
    end;

    local procedure Start(Before: Text)
    var S: Codeunit "G1C Set";
    begin
        Seed();
        S.Acts(Before);
    end;

    local procedure Saw(Expected: Text)
    var S: Codeunit "G1C Set";
    begin
        S.Is(Expected);
    end;

    [Test]
    procedure Rep_F_BtoD35()
    var V: Report "G1C Rep";
    begin
        Start('flag'); V.Change('dec35,unflag'); V.Run(); Saw('2 3 4 5');
    end;
}

codeunit 97985 "G1C 7"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert();
        end;
        Commit();
    end;

    local procedure Start(Before: Text)
    var S: Codeunit "G1C Set";
    begin
        Seed();
        S.Acts(Before);
    end;

    local procedure Saw(Expected: Text)
    var S: Codeunit "G1C Set";
    begin
        S.Is(Expected);
    end;

    [Test]
    procedure Rep_OwnSetToDec3()
    var V: Report "G1C Rep"; S: Codeunit "G1C Set";
    begin
        Seed(); S.Hold('flag'); V.Change('dec3'); V.Run(); Saw('2 3');
    end;
}

codeunit 97986 "G1C 8"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert();
        end;
        Commit();
    end;

    local procedure Start(Before: Text)
    var S: Codeunit "G1C Set";
    begin
        Seed();
        S.Acts(Before);
    end;

    local procedure Saw(Expected: Text)
    var S: Codeunit "G1C Set";
    begin
        S.Is(Expected);
    end;

    [Test]
    procedure Rep_OwnSetToTime()
    var V: Report "G1C Rep"; S: Codeunit "G1C Set";
    begin
        Seed(); S.Hold('flag'); V.Change('time'); V.Run();
    end;
}

codeunit 97987 "G1C 9"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert();
        end;
        Commit();
    end;

    local procedure Start(Before: Text)
    var S: Codeunit "G1C Set";
    begin
        Seed();
        S.Acts(Before);
    end;

    local procedure Saw(Expected: Text)
    var S: Codeunit "G1C Set";
    begin
        S.Is(Expected);
    end;

    [Test]
    procedure Port_F_BtoD35()
    var V: XmlPort "G1C Port"; Blob: Record "G1C Blob" temporary; Os: OutStream;
    begin
        Start('flag'); Blob.Data.CreateOutStream(Os); V.SetDestination(Os); V.Export(); Saw('2 3 4 5');
    end;
}

codeunit 97988 "G1C 10"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert();
        end;
        Commit();
    end;

    local procedure Start(Before: Text)
    var S: Codeunit "G1C Set";
    begin
        Seed();
        S.Acts(Before);
    end;

    local procedure Saw(Expected: Text)
    var S: Codeunit "G1C Set";
    begin
        S.Is(Expected);
    end;

    [Test]
    procedure Xml_Once_F_Back()
    var V: XmlPort "G1C Xml Once"; Blob: Record "G1C Blob" temporary; Os: OutStream; Is: InStream; Line, All: Text;
    begin
        Start('flag'); Blob.Data.CreateOutStream(Os); V.Change('unflag'); V.SetDestination(Os); V.Export();
        Saw('row2 post3');
        Blob.Data.CreateInStream(Is);
        while not Is.EOS() do begin Is.ReadText(Line); All += Line; end;
        if StrPos(All, '>2<') = 0 then Error('out %1', All);
    end;
}

codeunit 97989 "G1C 11"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert();
        end;
        Commit();
    end;

    local procedure Start(Before: Text)
    var S: Codeunit "G1C Set";
    begin
        Seed();
        S.Acts(Before);
    end;

    local procedure Saw(Expected: Text)
    var S: Codeunit "G1C Set";
    begin
        S.Is(Expected);
    end;

    [Test]
    procedure Text_Once_F_Back()
    var V: XmlPort "G1C Text Once"; Blob: Record "G1C Blob" temporary; Os: OutStream; Is: InStream; Line: Text;
    begin
        Start('flag'); Blob.Data.CreateOutStream(Os); V.Change('unflag'); V.SetDestination(Os); V.Export();
        Saw('row2 post3');
        Blob.Data.CreateInStream(Is);
        Is.ReadText(Line);
        if Line <> '"2"' then Error('out %1', Line);
    end;
}

codeunit 97990 "G1C 12"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert();
        end;
        Commit();
    end;

    local procedure Start(Before: Text)
    var S: Codeunit "G1C Set";
    begin
        Seed();
        S.Acts(Before);
    end;

    local procedure Saw(Expected: Text)
    var S: Codeunit "G1C Set";
    begin
        S.Is(Expected);
    end;

    [Test] [HandlerFunctions('SheetH')]
    procedure Worksheet_KeepsMain()
    var V: Page "G1C Sheet"; R: Record "G1C Row"; S: Codeunit "G1C Set";
    begin
        Start('flag'); V.SetTableView(R); V.RunModal(); S.Show();
    end;

    [ModalPageHandler]
    procedure SheetH(var P: TestPage "G1C Sheet")
    var S: Codeunit "G1C Set";
    begin
        S.Add(Format(P.Id.AsInteger()));
    end;
}

codeunit 97991 "G1C 13"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert();
        end;
        Commit();
    end;

    local procedure Start(Before: Text)
    var S: Codeunit "G1C Set";
    begin
        Seed();
        S.Acts(Before);
    end;

    local procedure Saw(Expected: Text)
    var S: Codeunit "G1C Set";
    begin
        S.Is(Expected);
    end;

    [Test] [HandlerFunctions('ListH')]
    procedure LookupModeList_KeepsMain()
    var V: Page "G1C List"; R: Record "G1C Row"; S: Codeunit "G1C Set";
    begin
        Start('flag'); V.SetTableView(R); V.LookupMode(true); V.RunModal(); S.Show();
    end;

    [ModalPageHandler]
    procedure ListH(var P: TestPage "G1C List")
    var S: Codeunit "G1C Set";
    begin
        S.Add(Format(P.Id.AsInteger()));
    end;
}

codeunit 97992 "G1C 14"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert();
        end;
        Commit();
    end;

    local procedure Start(Before: Text)
    var S: Codeunit "G1C Set";
    begin
        Seed();
        S.Acts(Before);
    end;

    local procedure Saw(Expected: Text)
    var S: Codeunit "G1C Set";
    begin
        S.Is(Expected);
    end;

    [Test]
    procedure Xml_Once_A_Back_KeepsMain()
    var V: XmlPort "G1C Xml Once"; Blob: Record "G1C Blob" temporary; Os: OutStream; S: Codeunit "G1C Set";
    begin
        Start(''); Blob.Data.CreateOutStream(Os); V.SetDestination(Os); V.Export(); S.Show();
    end;
}

codeunit 97993 "G1C 15"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert();
        end;
        Commit();
    end;

    local procedure Start(Before: Text)
    var S: Codeunit "G1C Set";
    begin
        Seed();
        S.Acts(Before);
    end;

    local procedure Saw(Expected: Text)
    var S: Codeunit "G1C Set";
    begin
        S.Is(Expected);
    end;

    [Test]
    procedure BooleanViewOfThreeValues_KeepsWords()
    var R: Record "G1C Row";
    begin
        R.SetFilter(Flag, 'true|false|true');
        Error('view %1', R.GetView(false));
    end;
}
