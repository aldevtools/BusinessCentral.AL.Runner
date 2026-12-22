enum 50600 "NB EX A"
{
    Extensible = true;
    value(0; Draft) { Caption = 'Draft A EN'; }
    value(1; Plain) { Caption = 'Plain A EN'; }
}

enum 50601 "NB EX B"
{
    Extensible = true;
    value(0; Draft) { Caption = 'Draft B EN'; }
    value(1; Plain) { Caption = 'Plain B EN'; }
}

enum 50602 "NB EX C"
{
    Extensible = true;
    value(0; Draft) { Caption = 'Draft C EN'; }
    value(1; Plain) { Caption = 'Plain C EN'; }
}

enum 50603 "NB EX D"
{
    Extensible = true;
    value(0; Draft) { Caption = 'Draft D EN'; }
    value(1; Plain) { Caption = 'Plain D EN'; }
}

enum 50604 "NB EX G"
{
    Extensible = true;
    value(0; Draft) { Caption = 'Draft G EN'; }
    value(1; Plain) { Caption = 'Plain G EN'; }
}

// An enum with an enum extension in its own app (merged `Enum` unit) and one in a second app (NB EX M Main).
enum 50605 "NB EX M"
{
    Extensible = true;
    value(0; Draft) { Caption = 'Draft M EN'; }
    value(1; Plain) { Caption = 'Plain M EN'; }
}

enumextension 50606 "NB EX M Own" extends "NB EX M"
{
    value(10; Own) { Caption = 'Own M EN'; }
}
