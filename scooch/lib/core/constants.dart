class AppConstants {
  static const supabaseUrl = 'https://ijouihfwbzdurxmkpfpk.supabase.co';
  static const supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imlqb3VpaGZ3YnpkdXJ4bWtwZnBrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzgxMzkwOTMsImV4cCI6MjA5MzcxNTA5M30.Eumoz7VimUpjl-JxuGaDn7VRgayUAl16epFv9bkCm5E';
  static const String googleMapsApiKey = 'AIzaSyB2SEVg03RlIZ4RXJyEeh78LpYRgpTDNnM';

  static const List<String> saMoods = [
    'Silent ride please 🤫',
    "Let's chat! 💬",
    'Music is fine 🎵',
    'Running late, please wait ⏱️',
  ];

  static const List<String> saProvinces = [
    'Gauteng', 'Western Cape', 'KwaZulu-Natal', 'Eastern Cape',
    'Limpopo', 'Mpumalanga', 'North West', 'Free State', 'Northern Cape',
  ];

  static const List<String> userRoles = ['Driver', 'Passenger', 'Both'];

  static const List<String> commuteSchedules = [
    'Weekdays (Mon–Fri)',
    'Monday–Wednesday',
    'Tuesday–Thursday',
    'Custom days',
  ];

  static const List<Map<String, String>> communityTypes = [
    {'type': 'university', 'label': 'University / College', 'icon': '🎓'},
    {'type': 'company', 'label': 'Company / Employer', 'icon': '🏢'},
    {'type': 'industrial_park', 'label': 'Industrial / Office Park', 'icon': '🏭'},
    {'type': 'estate', 'label': 'Estate / Complex', 'icon': '🏘️'},
    {'type': 'church', 'label': 'Church / Faith Community', 'icon': '⛪'},
    {'type': 'sports_club', 'label': 'Sports Club', 'icon': '⚽'},
    {'type': 'general', 'label': 'General Community', 'icon': '👥'},
  ];

  static const double avgFuelPriceLitre = 22.50;
  static const double avgFuelConsumptionLper100km = 8.5;
  static const double co2GramsPerLitre = 2310;
}
