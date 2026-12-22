// Enum extensions in the enum's own app (corpus PR 1929,
// localization/app-xliff/enum-ext-same-app/EnumExtSameApp.al): BC reads the merged unit
// `Enum <enum> - EnumValue <value> - Property Caption` and ignores the `EnumExtension` unit.
enum 50665 "NB EX SA"
{
    Extensible = true;
    value(0; Draft) { Caption = 'Draft SA EN'; }
    value(1; Plain) { Caption = 'Plain SA EN'; }
}

enumextension 50665 "NB EX SA Ext" extends "NB EX SA"
{
    value(10; Extra) { Caption = 'Extra SA EN'; }
    value(11; Merged) { Caption = 'Merged SA EN'; }
    value(12; ExtPlain) { Caption = 'ExtPlain SA EN'; }
    value(13; Both) { Caption = 'Both SA EN'; }
}

enum 50666 "NB EX SB"
{
    Extensible = true;
    value(0; Draft) { }
    value(1; Ready) { }
}

enumextension 50666 "NB EX SB Ext" extends "NB EX SB"
{
    value(10; Extra) { Caption = 'Extra SB EN'; }
}

enum 50667 "NB EX SC"
{
    Extensible = true;
    value(0; Draft) { }
    value(1; Ready) { }
}

enumextension 50667 "NB EX SC Ext" extends "NB EX SC"
{
    value(10; Merged) { Caption = 'Merged SC EN'; }
    value(11; Extra) { Caption = 'Extra SC EN'; }
}

enum 50668 "NB EX SD"
{
    Extensible = true;
    value(0; Draft) { Caption = 'Draft SD EN'; }
    value(1; Ready) { Caption = 'Ready SD EN'; }
}

enumextension 50668 "NB EX SD Ext" extends "NB EX SD"
{
    value(10; Extra) { Caption = 'Extra SD EN'; }
}

// Two enum extensions of one enum in its own app.
enum 50669 "NB EX SE"
{
    Extensible = true;
    value(0; Draft) { Caption = 'Draft SE EN'; }
    value(1; Plain) { Caption = 'Plain SE EN'; }
}

enumextension 50669 "NB EX SE One" extends "NB EX SE"
{
    value(10; One) { Caption = 'One SE EN'; }
}

enumextension 50670 "NB EX SE Two" extends "NB EX SE"
{
    value(20; Two) { Caption = 'Two SE EN'; }
}

enumextension 50671 "NB EX M Main" extends "NB EX M"
{
    value(20; MMain) { Caption = 'MMain EN'; }
}
