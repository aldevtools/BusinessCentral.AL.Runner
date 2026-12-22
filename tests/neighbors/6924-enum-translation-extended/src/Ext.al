// Neighbors of the pinned shape localization/enum-ext-xliff/RxXlStatusExtTests.al (al-runner issue 6924): Format and
// Evaluate of an extensible enum whose own app ships a translation file and that other apps extend.
enumextension 50660 "NB EX A Main" extends "NB EX A"
{
    value(10; AExtra) { Caption = 'AExtra EN'; }
    value(11; APlain) { Caption = 'APlain EN'; }
}

enumextension 50661 "NB EX C Main" extends "NB EX C"
{
    value(10; CMain) { Caption = 'CMain EN'; }
}

enumextension 50662 "NB EX F Main" extends "NB EX F"
{
    value(10; FExtra) { Caption = 'FExtra EN'; }
}

table 50660 "NB EX Row"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; S; Enum "NB EX A") { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}
