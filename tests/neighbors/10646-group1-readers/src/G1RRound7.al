// Round 7: the measured Card opens, the read-ahead after a Skip and below a table parent, and a LinkTable element.
// The read-ahead after a Skip, and below a table element (corpus-pr2583:"REC FG1 R7 Read Ahead Tests").
table 98000 "G1C Par" { fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } } keys { key(PK; Id) { } } }

xmlport 98001 "G1C Skip Once"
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
                    if S.First() then begin S.Acts('unflag'); currXMLport.Skip(); end;
                end;
            }
        }
    }
    trigger OnPostXmlPort()
    var S: Codeunit "G1C Set";
    begin
        S.Add('post' + Format(Rows.Id));
    end;
}

xmlport 98002 "G1C Parent Once"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Par; "G1C Par")
            {
                fieldelement(P; Par.Id) { }
                tableelement(Rows; "G1C Row")
                {
                    MinOccurs = Once;
                    MaxOccurs = Once;
                    fieldelement(Id; Rows.Id) { }
                    trigger OnAfterGetRecord()
                    var S: Codeunit "G1C Set";
                    begin
                        S.Add('row' + Format(Rows.Id));
                        if S.First() then S.Acts('unflag');
                    end;
                }
                trigger OnAfterGetRecord()
                var S: Codeunit "G1C Set";
                begin
                    S.Add('par' + Format(Par.Id) + '/' + Format(Rows.Id));
                end;
            }
        }
    }
    trigger OnPostXmlPort()
    var S: Codeunit "G1C Set";
    begin
        S.Add('post' + Format(Rows.Id));
    end;
}

// corpus-pr2583:"REC FG1 R8 Held Row Tests" OneRow: no next row, the record keeps its own.
xmlport 98003 "G1C Linked Once"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Par; "G1C Par")
            {
                fieldelement(P; Par.Id) { }
                tableelement(Rows; "G1C Row")
                {
                    LinkTable = Par;
                    LinkFields = Flag = field(Flag);
                    MaxOccurs = Once;
                    fieldelement(Id; Rows.Id) { }
                    trigger OnAfterGetRecord()
                    var S: Codeunit "G1C Set";
                    begin
                        S.Acts('unflag');
                    end;
                }
            }
        }
    }
    trigger OnPostXmlPort()
    var S: Codeunit "G1C Set";
    begin
        S.Add('post' + Format(Rows.Id));
    end;
}

codeunit 98004 "G1C 20"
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
    procedure Card_BlankRecordStatement()
    var R: Record "G1C Row";
    begin
        Start('flag'); Page.RunModal(Page::"G1C Card", R); Saw('2');
    end;
    [ModalPageHandler]
    procedure CardH(var P: TestPage "G1C Card")
    var S: Codeunit "G1C Set";
    begin
        S.Add(Format(P.Id.AsInteger()));
    end;
}

codeunit 98005 "G1C 21"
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
    procedure Card_DecimalSet()
    var V: Page "G1C Card";
    begin
        Start('dec35'); V.RunModal(); Saw('3');
    end;
    [ModalPageHandler]
    procedure CardH(var P: TestPage "G1C Card")
    var S: Codeunit "G1C Set";
    begin
        S.Add(Format(P.Id.AsInteger()));
    end;
}

codeunit 98006 "G1C 22"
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

    local procedure Rows3()
    var R: Record "G1C Row";
    begin
        Start('flag'); R.SetFilter(Id, '>3'); R.DeleteAll();
    end;
    [Test]
    procedure Xml_Once_Skip_Back()
    var V: XmlPort "G1C Skip Once"; Blob: Record "G1C Blob" temporary; Os: OutStream;
    begin
        Rows3(); Blob.Data.CreateOutStream(Os); V.SetDestination(Os); V.Export(); Saw('row2 post3');
    end;
}

codeunit 98007 "G1C 23"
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

    local procedure Rows3()
    var R: Record "G1C Row";
    begin
        Start('flag'); R.SetFilter(Id, '>3'); R.DeleteAll();
    end;
    [Test]
    procedure Xml_TableParent_Once_Back()
    var V: XmlPort "G1C Parent Once"; P: Record "G1C Par"; Blob: Record "G1C Blob" temporary; Os: OutStream; I: Integer;
    begin
        Rows3();
        for I := 1 to 2 do begin P.Id := I; P.Insert(); end;
        Blob.Data.CreateOutStream(Os); V.SetDestination(Os); V.Export(); Saw('par1/0 row2 par2/3 row1 post2');
    end;
}

codeunit 98008 "G1C 24"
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

    local procedure Rows3()
    var R: Record "G1C Row";
    begin
        Start('flag'); R.SetFilter(Id, '>3'); R.DeleteAll();
    end;
    [Test]
    procedure Xml_Linked_Once_Changed()
    var V: XmlPort "G1C Linked Once"; P: Record "G1C Par"; Blob: Record "G1C Blob" temporary; Os: OutStream;
    begin
        Rows3(); P.Id := 1; P.Flag := true; P.Insert();
        Blob.Data.CreateOutStream(Os); V.SetDestination(Os); V.Export(); Saw('post2');
    end;
}

// corpus-pr2583:"REC FG1 R8 Held Row Tests" EmptyParent_TabL: a parent without a row leaves the record as it is.
xmlport 98009 "G1C Held Once"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Par; "G1C Par")
            {
                fieldelement(P; Par.Id) { }
                tableelement(Rows; "G1C Row")
                {
                    LinkTable = Par;
                    LinkFields = Flag = field(Flag);
                    MinOccurs = Once;
                    MaxOccurs = Once;
                    fieldelement(Id; Rows.Id) { }
                    trigger OnAfterGetRecord()
                    var S: Codeunit "G1C Set";
                    begin
                        S.Add('row' + Format(Rows.Id));
                    end;
                }
            }
        }
    }
}

codeunit 98010 "G1C 25"
{
    Subtype = Test;

    [Test]
    procedure Xml_Linked_Once_HeldInEmptyPass()
    var V: XmlPort "G1C Held Once"; P: Record "G1C Par"; R: Record "G1C Row"; Blob: Record "G1C Blob" temporary; Os: OutStream; Is: InStream; S: Codeunit "G1C Set"; Line, All: Text; I: Integer;
    begin
        for I := 1 to 3 do begin R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert(); end;
        R.Get(2); R.Delete();
        P.Id := 1; P.Insert(); P.Id := 2; P.Flag := true; P.Insert();
        Commit();
        Blob.Data.CreateOutStream(Os); V.SetDestination(Os); V.Export(); S.Is('row1');
        Blob.Data.CreateInStream(Is);
        while not Is.EOS() do begin Is.ReadText(Line); All += Line; end;
        if StrPos(All, '<P>2</P>') = 0 then Error('out %1', All);
        if StrPos(CopyStr(All, StrPos(All, '<P>2</P>')), '<Id>3</Id>') = 0 then Error('out %1', All);
    end;
}

// corpus-pr2583:"REC FG1 R7 Page View Tests" PageView_L_Oth: a SourceTableView on another field, beside another variable's set.
page 98011 "G1C PV Oth"
{
    PageType = List;
    SourceTable = "G1C Row";
    SourceTableView = sorting(Id) where(Dec = filter(2 .. 4));
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } } } }
    trigger OnOpenPage()
    var S: Codeunit "G1C Set";
    begin
        S.Add('open:' + Format(Rec.Id));
    end;
}

codeunit 98012 "G1C 26"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('PvH')]
    procedure PageView_List_OtherField()
    var R: Record "G1C Row"; S: Codeunit "G1C Set"; V: Page "G1C PV Oth"; I: Integer;
    begin
        for I := 1 to 5 do begin R.Id := I; R.Flag := I mod 2 = 0; R.Dec := I; R.Insert(); end;
        Commit();
        S.Acts('flag');
        V.RunModal();
        S.Is('open:0 2');
    end;

    [ModalPageHandler]
    procedure PvH(var P: TestPage "G1C PV Oth")
    var S: Codeunit "G1C Set";
    begin
        S.Add(Format(P.Id.AsInteger()));
    end;
}
