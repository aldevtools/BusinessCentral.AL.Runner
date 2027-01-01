enum 50370 "N12762 Kind"
{
    value(0; Alpha) { }
    value(1; Beta) { Caption = 'Beta'; }
    value(2; Gamma) { Caption = 'Second one'; }
    value(3; Delta) { Caption = ''; }
}

enum 50371 "N12762 Translated"
{
    value(0; One) { Caption = 'One caption'; }
}

table 50370 "N12762 Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Txt; Text[100]) { }
        field(3; Num; Integer) { }
        field(4; Kind; Enum "N12762 Kind") { }
        field(5; Opt; Option)
        {
            OptionMembers = Alpha,Beta,Gamma;
            OptionCaption = 'Alpha,Beta,Third';
        }
        field(6; DF; DateFormula) { }
        field(7; Body; Blob) { }
        field(8; Gap; Option)
        {
            OptionMembers = Alpha,Beta,Gamma;
            OptionCaption = 'Alpha,,Third';
        }
        field(9; Tabbed; Option)
        {
            OptionMembers = Alpha,Beta;
            OptionCaption = 'o	p,q';
        }
        field(10; Longer; Option)
        {
            OptionMembers = Alpha,Beta;
            OptionCaption = 'a,b,c';
        }
        field(11; LongerGap; Option)
        {
            OptionMembers = Alpha,Beta;
            OptionCaption = 'a,b,,d';
        }
    }
    keys
    {
        key(PK; "Code") { }
    }
}

// A column over a global Text variable.
report 50370 "N12762 Global"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "N12762 Row")
        {
            column(V; Value) { }
        }
    }

    var
        Value: Text;

    procedure SetValue(NewValue: Text)
    begin
        Value := NewValue;
    end;
}

// A column over a stored Text field of the data item.
report 50371 "N12762 Own Field"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "N12762 Row")
        {
            column(V; Txt) { }
        }
    }
}

// A column over an Option field whose caption has a TAB.
report 50373 "N12762 Option Caption"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "N12762 Row")
        {
            column(V; Tabbed) { }
        }
    }
}

// A column over a Code value.
report 50372 "N12762 Code Value"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "N12762 Row")
        {
            column(V; Value) { }
        }
    }

    var
        Value: Code[20];

    procedure SetValue(NewValue: Code[20])
    begin
        Value := NewValue;
    end;
}
