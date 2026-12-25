// A write to the element's record in a FixedText port is not measured: the expected strings are main's.
table 78969 "NB XF Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { }
    }
}

xmlport 78970 "NB XF HIGH"
{
    Format = FixedText;
    Direction = Export;
    UseRequestPage = false;
    TextEncoding = UTF8;
    RecordSeparator = '<None>';

    schema
    {
        textelement(Root)
        {
            tableelement(R; "NB XF Row")
            {
                fieldelement(Id; R.Id)
                {
                    Width = 4;
                }

                trigger OnAfterGetRecord()
                begin
                    R.Id := R.Id + 1000;
                end;
            }
        }
    }
}

xmlport 78971 "NB XF TO30"
{
    Format = FixedText;
    Direction = Export;
    UseRequestPage = false;
    TextEncoding = UTF8;
    RecordSeparator = '<None>';

    schema
    {
        textelement(Root)
        {
            tableelement(R; "NB XF Row")
            {
                fieldelement(Id; R.Id)
                {
                    Width = 2;
                }

                trigger OnAfterGetRecord()
                begin
                    R.Id := 30;
                end;
            }
        }
    }
}

xmlport 78972 "NB XF RENHIGH"
{
    Format = FixedText;
    Direction = Export;
    UseRequestPage = false;
    TextEncoding = UTF8;
    RecordSeparator = '<None>';

    schema
    {
        textelement(Root)
        {
            tableelement(R; "NB XF Row")
            {
                fieldelement(Id; R.Id)
                {
                    Width = 4;
                }

                trigger OnAfterGetRecord()
                begin
                    R.Rename(R.Id + 1000);
                end;
            }
        }
    }
}

xmlport 78973 "NB XF DESC"
{
    Format = FixedText;
    Direction = Export;
    UseRequestPage = false;
    TextEncoding = UTF8;
    RecordSeparator = '<None>';

    schema
    {
        textelement(Root)
        {
            tableelement(R; "NB XF Row")
            {
                fieldelement(Id; R.Id)
                {
                    Width = 2;
                }

                trigger OnAfterGetRecord()
                begin
                    R.SetAscending(Id, false);
                end;
            }
        }
    }
}

xmlport 78974 "NB XF FILTER"
{
    Format = FixedText;
    Direction = Export;
    UseRequestPage = false;
    TextEncoding = UTF8;
    RecordSeparator = '<None>';

    schema
    {
        textelement(Root)
        {
            tableelement(R; "NB XF Row")
            {
                fieldelement(Id; R.Id)
                {
                    Width = 2;
                }

                trigger OnAfterGetRecord()
                begin
                    R.SetRange(Id, 10);
                end;
            }
        }
    }
}

codeunit 78966 "NB XF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Fixed_HIGH()
    begin
        Check(Xmlport::"NB XF HIGH", '101010201030');
    end;

    [Test]
    procedure Fixed_TO30()
    begin
        Check(Xmlport::"NB XF TO30", '303030');
    end;

    [Test]
    procedure Fixed_RENHIGH()
    begin
        Check(Xmlport::"NB XF RENHIGH", '101010201030');
    end;

    [Test]
    procedure Fixed_DESC()
    begin
        Check(Xmlport::"NB XF DESC", '102030');
    end;

    [Test]
    procedure Fixed_FILTER()
    begin
        Check(Xmlport::"NB XF FILTER", '102030');
    end;

    local procedure Check(Port: Integer; Expected: Text)
    var
        R: Record "NB XF Row";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
        Actual: Text;
        Id: Integer;
    begin
        R.DeleteAll();
        for Id := 1 to 3 do begin
            R.Id := Id * 10;
            R.Insert();
        end;
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Xmlport.Export(Port, OutS);
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(Actual);
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;
}
