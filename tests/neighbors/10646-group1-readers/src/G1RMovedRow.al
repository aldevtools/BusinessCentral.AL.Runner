// The rows an XmlPort export writes when OnAfterGetRecord of the first row moves, keys or resets its own record. Expected
// lines: the cells of corpus-pr2583:"REC FG1 R9 Moved Row Tests" (three rows per parent, the body runs on the first row).
table 98013 "G1W Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; ParentId; Integer) { }
        field(3; Flag; Boolean) { }
        field(4; Val; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(K2; Val) { }
    }
}

table 98014 "G1W Par"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 98013 "G1W Log"
{
    SingleInstance = true;

    var
        Seen: Text;
        Body: Text;
        Calls: Integer;

    procedure Start(NewBody: Text; Parents: Integer; Linked: Boolean)
    var
        P: Record "G1W Par";
        R: Record "G1W Row";
        I: Integer;
    begin
        R.DeleteAll();
        P.DeleteAll();
        for I := 1 to 3 do begin
            Row(I * 10, 1, I);
            if Linked and (Parents = 2) then
                Row(100 + I * 10, 2, I);
        end;
        for I := 1 to Parents do begin
            P.Id := I;
            P.Insert();
        end;
        Body := NewBody;
        Calls := 0;
        Seen := '';
    end;

    local procedure Row(Id: Integer; ParentId: Integer; Nth: Integer)
    var
        R: Record "G1W Row";
        Vals: List of [Integer];
    begin
        Vals.Add(2);
        Vals.Add(4);
        Vals.Add(1);
        R.Id := Id;
        R.ParentId := ParentId;
        R.Flag := Nth <> 2;
        R.Val := Vals.Get(Nth);
        R.Insert();
    end;

    procedure Add(Line: Text)
    begin
        if StrLen(Seen) > 800 then
            Error('loop %1', Seen);
        if Seen = '' then
            Seen := Line
        else
            Seen += ' ' + Line;
    end;

    procedure Move(var C: Record "G1W Row")
    begin
        Calls += 1;
        if Calls > 1 then
            exit;
        case Body of
            'Next':
                if C.Next() = 0 then;
            'GetFar':
                if C.Get(30) then;
            'KeyAft':
                C.Id := 25;
            'RangeHi':
                C.SetRange(Id, 25, 99);
            'SetKey':
                C.SetCurrentKey(Val);
            'Desc':
                C.Ascending(false);
            'Reset':
                C.Reset();
            'Clear':
                Clear(C);
        end;
    end;

    procedure Snap(var C: Record "G1W Row"): Text
    begin
        exit(StrSubstNo('%1.%2.%3.%4', C.Id, C.ParentId, Format(C.Flag, 0, 2), C.Val));
    end;

    procedure Saw(Expected: Text)
    begin
        if Seen <> Expected then
            Error('saw %1', Seen);
    end;
}

// Below a text element.
xmlport 98013 "G1W Text"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(R)
        {
            tableelement(C; "G1W Row")
            {
                MinOccurs = Once;
                MaxOccurs = Unbounded;
                fieldelement(I; C.Id) { }
                trigger OnAfterGetRecord()
                var
                    L: Codeunit "G1W Log";
                begin
                    L.Add('row' + Format(C.Id));
                    L.Move(C);
                end;
            }
            textelement(A)
            {
                trigger OnBeforePassVariable()
                var
                    L: Codeunit "G1W Log";
                begin
                    L.Add('after' + L.Snap(C) + '(' + C.GetFilters() + '|' + C.CurrentKey() + '|' + Format(C.Ascending()) + ')');
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    var
        L: Codeunit "G1W Log";
    begin
        L.Add('post' + L.Snap(C));
    end;
}

// Below a table element, without LinkTable.
xmlport 98014 "G1W Unlinked"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(R)
        {
            tableelement(P; "G1W Par")
            {
                fieldelement(K; P.Id) { }
                tableelement(C; "G1W Row")
                {
                    MinOccurs = Once;
                    MaxOccurs = Unbounded;
                    fieldelement(I; C.Id) { }
                    trigger OnAfterGetRecord()
                    var
                        L: Codeunit "G1W Log";
                    begin
                        L.Add('row' + Format(C.Id));
                        L.Move(C);
                    end;
                }
                textelement(A)
                {
                    trigger OnBeforePassVariable()
                    var
                        L: Codeunit "G1W Log";
                    begin
                        L.Add('after' + L.Snap(C) + '(' + C.GetFilters() + '|' + C.CurrentKey() + '|' + Format(C.Ascending()) + ')');
                    end;
                }
                trigger OnAfterGetRecord()
                var
                    L: Codeunit "G1W Log";
                begin
                    L.Add('par' + Format(P.Id) + '/' + Format(C.Id));
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    var
        L: Codeunit "G1W Log";
    begin
        L.Add('post' + L.Snap(C));
    end;
}

// Below a table element, linked to it.
xmlport 98015 "G1W Linked"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(R)
        {
            tableelement(P; "G1W Par")
            {
                fieldelement(K; P.Id) { }
                tableelement(C; "G1W Row")
                {
                    MinOccurs = Once;
                    MaxOccurs = Unbounded;
                    LinkTable = P;
                    LinkFields = ParentId = field(Id);
                    fieldelement(I; C.Id) { }
                    trigger OnAfterGetRecord()
                    var
                        L: Codeunit "G1W Log";
                    begin
                        L.Add('row' + Format(C.Id));
                        L.Move(C);
                    end;
                }
                textelement(A)
                {
                    trigger OnBeforePassVariable()
                    var
                        L: Codeunit "G1W Log";
                    begin
                        L.Add('after' + L.Snap(C) + '(' + C.GetFilters() + '|' + C.CurrentKey() + '|' + Format(C.Ascending()) + ')');
                    end;
                }
                trigger OnAfterGetRecord()
                var
                    L: Codeunit "G1W Log";
                begin
                    L.Add('par' + Format(P.Id) + '/' + Format(C.Id));
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    var
        L: Codeunit "G1W Log";
    begin
        L.Add('post' + L.Snap(C));
    end;
}

// No cell sets a key in OnPreXmlItem before a later pass: that stays refused.
xmlport 98016 "G1W Pre Key"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(R)
        {
            tableelement(P; "G1W Par")
            {
                fieldelement(K; P.Id) { }
                tableelement(C; "G1W Row")
                {
                    MinOccurs = Once;
                    MaxOccurs = Unbounded;
                    fieldelement(I; C.Id) { }
                    trigger OnPreXmlItem()
                    begin
                        if P.Id = 2 then
                            C.SetCurrentKey(Val);
                    end;
                }
            }
        }
    }
}

// No cell sets a key in OnPreXmlItem of two passes: that stays refused.
xmlport 98021 "G1W Pre Key Every"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(R)
        {
            tableelement(P; "G1W Par")
            {
                fieldelement(K; P.Id) { }
                tableelement(C; "G1W Row")
                {
                    MinOccurs = Once;
                    MaxOccurs = Unbounded;
                    fieldelement(I; C.Id) { }
                    trigger OnPreXmlItem()
                    begin
                        C.SetCurrentKey(Val);
                    end;
                }
            }
        }
    }
}

codeunit 98016 "G1W Tests"
{
    Subtype = Test;

    [Test]
    procedure Text_Next()
    begin
        TextCell('Next', 'row10 row30 after30.1.1.1(|Id|Yes) post30.1.1.1');
    end;

    [Test]
    procedure Text_SetKey()
    begin
        TextCell('SetKey', 'row10 row20 after20.1.0.4(|Val|Yes) post20.1.0.4');
    end;

    [Test]
    procedure Text_RangeHi()
    begin
        TextCell('RangeHi', 'row10 row30 after30.1.1.1(Id: 25..99|Id|Yes) post30.1.1.1');
    end;

    [Test]
    procedure Linked_GetFar()
    begin
        LinkedCell('GetFar', 1, 'par1/0 row10 after30.1.1.1(|Id|Yes) post30.1.1.1');
    end;

    [Test]
    procedure Linked_KeyAft()
    begin
        LinkedCell('KeyAft', 1, 'par1/0 row10 row30 after30.1.1.1(|Id|Yes) post30.1.1.1');
    end;

    [Test]
    procedure Linked_SetKey_SecondPass()
    begin
        LinkedCell('SetKey', 2,
            'par1/0 row10 row20 after20.1.0.4(|Val|Yes) par2/20 row110 row120 row130 after130.2.1.1(|Id|Yes) post130.2.1.1');
    end;

    [Test]
    procedure Linked_Reset_DropsLink()
    begin
        LinkedCell('Reset', 2,
            'par1/0 row10 row20 row30 row110 row120 row130 after130.2.1.1(|Id|Yes) par2/130 row110 row120 row130 after130.2.1.1(|Id|Yes) post130.2.1.1');
    end;

    [Test]
    procedure Linked_Clear_DropsLink()
    begin
        LinkedCell('Clear', 2,
            'par1/0 row10 row10 row20 row30 row110 row120 row130 after130.2.1.1(|Id|Yes) par2/130 row110 row120 row130 after130.2.1.1(|Id|Yes) post130.2.1.1');
    end;

    [Test]
    procedure Unlinked_SetKey_SecondPass()
    begin
        UnlinkedCell('SetKey',
            'par1/0 row10 row20 after20.1.0.4(|Val|Yes) par2/20 row10 row20 row30 after30.1.1.1(|Id|Yes) post30.1.1.1');
    end;

    [Test]
    procedure Unlinked_Desc_SecondPass()
    begin
        UnlinkedCell('Desc',
            'par1/0 row10 after10.1.1.2(|Id|No) par2/10 row10 row20 row30 after30.1.1.1(|Id|Yes) post30.1.1.1');
    end;

    [Test]
    procedure Unlinked_KeySetInPreTrigger_ThirdPass()
    var
        L: Codeunit "G1W Log";
        V: XmlPort "G1W Pre Key";
        Blob: Record "G1C Blob" temporary;
        Os: OutStream;
    begin
        L.Start('', 3, false);
        Blob.Data.CreateOutStream(Os);
        V.SetDestination(Os);
        V.Export();
    end;

    local procedure TextCell(Body: Text; Expected: Text)
    var
        L: Codeunit "G1W Log";
        V: XmlPort "G1W Text";
        Blob: Record "G1C Blob" temporary;
        Os: OutStream;
    begin
        L.Start(Body, 1, false);
        Blob.Data.CreateOutStream(Os);
        V.SetDestination(Os);
        V.Export();
        L.Saw(Expected);
    end;

    local procedure UnlinkedCell(Body: Text; Expected: Text)
    var
        L: Codeunit "G1W Log";
        V: XmlPort "G1W Unlinked";
        Blob: Record "G1C Blob" temporary;
        Os: OutStream;
    begin
        L.Start(Body, 2, false);
        Blob.Data.CreateOutStream(Os);
        V.SetDestination(Os);
        V.Export();
        L.Saw(Expected);
    end;

    local procedure LinkedCell(Body: Text; Parents: Integer; Expected: Text)
    var
        L: Codeunit "G1W Log";
        V: XmlPort "G1W Linked";
        Blob: Record "G1C Blob" temporary;
        Os: OutStream;
    begin
        L.Start(Body, Parents, true);
        Blob.Data.CreateOutStream(Os);
        V.SetDestination(Os);
        V.Export();
        L.Saw(Expected);
    end;
}

codeunit 98021 "G1W Refused Tests"
{
    Subtype = Test;

    [Test]
    procedure KeptAsMain_KeySetInPreTriggerOfEveryPass()
    var
        L: Codeunit "G1W Log";
        V: XmlPort "G1W Pre Key Every";
        Blob: Record "G1C Blob" temporary;
        Os: OutStream;
    begin
        L.Start('', 3, false);
        Blob.Data.CreateOutStream(Os);
        V.SetDestination(Os);
        V.Export();
    end;
}
