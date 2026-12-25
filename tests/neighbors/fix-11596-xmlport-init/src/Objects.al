table 50100 "NB Init Row"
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

codeunit 50100 "NB Init Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        Mode: Text;

    procedure Arm(NewMode: Text)
    begin
        Entries := '';
        Mode := NewMode;
    end;

    procedure ModeIs(Value: Text): Boolean
    begin
        exit(Mode = Value);
    end;

    procedure Disarm()
    begin
        Mode := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Get(): Text
    begin
        exit(Entries);
    end;
}

xmlport 50100 "NB Init Port"
{
    Format = VariableText;

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Init Row")
            {
                MinOccurs = Zero;
                fieldelement(Id; Row.Id) { }
            }
        }
    }

    trigger OnInitXmlPort()
    begin
        Log.Add('init');
        if Log.ModeIs('quit') then
            currXMLport.Quit();
        if Log.ModeIs('error') then begin
            Log.Disarm();
            Error('init failed');
        end;
    end;

    trigger OnPreXmlPort()
    begin
        Log.Add('pre');
    end;

    var
        Log: Codeunit "NB Init Log";

    procedure Note(Value: Text)
    begin
        Log.Add('note ' + Value);
    end;

    procedure SelfUse()
    begin
        currXMLport.Note('self');
    end;
}

xmlport 50101 "NB Plain Port"
{
    Format = VariableText;

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Init Row")
            {
                MinOccurs = Zero;
                fieldelement(Id; Row.Id) { }
            }
        }
    }

    procedure Note(): Text
    begin
        exit('plain');
    end;
}

xmlport 50102 "NB Export Only Port"
{
    Format = VariableText;
    Direction = Export;

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Init Row")
            {
                MinOccurs = Zero;
                fieldelement(Id; Row.Id) { }
            }
        }
    }

    trigger OnInitXmlPort()
    begin
        currXMLport.Quit();
    end;
}
