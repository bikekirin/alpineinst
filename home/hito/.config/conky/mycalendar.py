import calendar, datetime
now = datetime.datetime.now()
print(f"    {calendar.month_name[now.month]} {now.year}")
print("Su Mo Tu We Th Fr Sa")
for week in calendar.Calendar(firstweekday=6).monthdatescalendar(now.year, now.month):
    cells = []
    for day in week:
        if day.month != now.month:
            cells.append(f"${{color grey}}{day.day:2d}${{color}}")
        elif day == now.date():
            cells.append(f"${{color green}}{day.day:2d}${{color}}")
        else:
            cells.append(f"{day.day:2d}")
    print(" ".join(cells))
