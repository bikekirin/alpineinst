import calendar, datetime
today = datetime.date.today()
cal = calendar.Calendar(firstweekday=6)
print(f"{today.strftime('%b')} {today.year}".center(33))
print("Su   Mo   Tu   We   Th   Fr   Sa")
for week in cal.monthdatescalendar(today.year, today.month):
    cells = []
    for d in week:
        if d == today:
            cells.append(f"${{color yellow}}{d.day:2d}${{color}}")
        elif d.month != today.month:
            cells.append(f"${{color grey}}{d.day:2d}${{color}}")
        else:
            cells.append(f"{d.day:2d}")
    print("   ".join(cells))
