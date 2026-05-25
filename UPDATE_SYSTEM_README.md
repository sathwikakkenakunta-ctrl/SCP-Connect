# In-App Update System Implementation

A complete, production-ready in-app update system for Flutter apps using Supabase backend.

## 🚀 Features

- **Automatic Version Checking**: Checks for updates on app startup and resume
- **Beautiful Update Dialog**: Modern, animated dialog with version comparison
- **Force Update Support**: Mandatory updates that cannot be skipped
- **Semantic Versioning**: Proper version comparison (1.0.0 < 1.0.1 < 1.1.0)
- **Error Handling**: Comprehensive error handling with user-friendly messages
- **Security**: URL validation, trusted source checking, file size limits
- **Offline Support**: Graceful handling of network issues
- **Role-Based Updates**: Different update policies for different user roles

## 📋 Requirements

### Database Setup

Run the SQL migration in `database_migrations/001_create_app_versions_table.sql`:

```sql
-- Create app_versions table
CREATE TABLE app_versions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    version TEXT NOT NULL,
    apk_url TEXT NOT NULL,
    force_update BOOLEAN DEFAULT FALSE,
    changelog TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### Flutter Dependencies

```bash
flutter pub add package_info_plus url_launcher device_info_plus upgrader dio
```

## 🏗️ Architecture

```
lib/core/
├── models/
│   └── app_version.dart           # App version model with comparison
├── services/
│   ├── update_service.dart         # Core update checking logic
│   ├── update_checker.dart         # Automatic update checker
│   └── update_error_handler.dart  # Error handling & security
├── widgets/
│   ├── update_dialog.dart          # Beautiful update dialog
│   └── app_wrapper.dart           # App wrapper for integration
```

## 🔧 Integration

### 1. Main.dart Setup

```dart
import 'core/widgets/app_wrapper.dart';

class SmartERPApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AppWrapper(
      child: MaterialApp(
        // ... your app configuration
        home: const SplashScreen(),
      ),
    );
  }
}
```

### 2. Navigation Integration

Add `UpdateCheckerMixin` to your main navigation:

```dart
class _MainNavigationState extends State<MainNavigation> with UpdateCheckerMixin {
  // Update checking is now automatic!
}
```

## 📱 How It Works

### Automatic Checking

The system automatically checks for updates:
- **On App Startup**: Initial check when app launches
- **On App Resume**: Check when app comes to foreground (30min cooldown)
- **Periodic**: Every 6 hours in background

### Update Flow

1. **Version Check**: Compare current app version with latest in database
2. **Validation**: Verify update URL and version format
3. **Dialog Display**: Show beautiful update dialog with options
4. **Download**: Open APK URL in browser for user to download
5. **Install**: User installs the APK manually

### Force Updates

When `force_update = true`:
- User cannot skip the update
- "Later" button is hidden
- App must be updated to continue

## 🗄️ Database Management

### Add New Version

```sql
INSERT INTO app_versions (version, apk_url, force_update, changelog) VALUES
('1.1.0', 
 'https://your-project.supabase.co/storage/v1/object/public/app/app-release.apk',
 false, 
 'New features: Calendar improvements, bug fixes');
```

### Force Critical Update

```sql
INSERT INTO app_versions (version, apk_url, force_update, changelog) VALUES
('1.2.0', 
 'https://your-project.supabase.co/storage/v1/object/public/app/app-release.apk',
 true, 
 'Critical security update - immediate action required');
```

## 🛡️ Security Features

### URL Validation
- Only allows HTTPS URLs
- Restricts to trusted domains (supabase.co, github.com)
- Validates file extension (.apk)

### Version Validation
- Semantic versioning format (x.y.z)
- Prevents malformed version strings
- Proper version comparison logic

### File Size Limits
- Maximum 100MB download size
- Prevents extremely large downloads

## 🔧 Configuration

### Update Checker Settings

```dart
// In update_checker.dart
static const Duration _checkInterval = Duration(hours: 6);     // Background check frequency
static const Duration _checkCooldown = Duration(minutes: 5);   // Manual check cooldown
static const Duration _networkTimeout = Duration(seconds: 30); // Request timeout
```

### Security Settings

```dart
// In update_error_handler.dart
const maxFileSize = 100 * 1024 * 1024; // 100MB max file size
const trustedDomains = ['supabase.co', 'github.com']; // Trusted download sources
```

## 🎨 UI Customization

### Update Dialog Styling

The update dialog uses your app's theme automatically:
- Respects light/dark mode
- Uses your app's color scheme
- Smooth animations and transitions

### Custom Styling

You can customize the dialog by modifying `update_dialog.dart`:
- Change colors and gradients
- Modify animations
- Add custom branding

## 🐛 Error Handling

### Network Errors
- No internet connection
- Server timeouts
- HTTP errors

### Validation Errors
- Invalid version format
- Malformed URLs
- File size exceeded

### User-Friendly Messages
All errors are translated into user-friendly messages with retry options where appropriate.

## 📊 Analytics & Logging

### Debug Logging
Enable debug logging to see update system activity:

```dart
UpdateChecker.instance.logDeviceInfo();
```

### Error Tracking
All errors are logged with:
- Error message and code
- Stack trace
- Timestamp
- Device information

## 🔍 Testing

### Manual Testing

1. **Add Test Version**: Insert a test version in database
2. **Check Dialog**: Verify update dialog appears
3. **Test Download**: Confirm APK download works
4. **Force Update**: Test force update behavior

### Automated Testing

```dart
// Test update checking
await UpdateChecker.instance.checkForUpdates();

// Test error handling
await UpdateErrorHandler.instance.handleError(error);

// Test security validation
bool isValid = UpdateSecurity.instance.isTrustedSource(url);
```

## 🚀 Deployment

### Production Checklist

- [ ] Run SQL migration in production
- [ ] Upload APK to Supabase Storage
- [ ] Insert version record in database
- [ ] Test update flow with production APK
- [ ] Verify force update functionality
- [ ] Check error handling scenarios

### APK Upload Process

1. Build release APK: `flutter build apk --release`
2. Upload to Supabase Storage
3. Get public URL
4. Insert version record in database

## 🔄 Version Management

### Semantic Versioning

Follow semantic versioning: `MAJOR.MINOR.PATCH`

- **MAJOR**: Breaking changes (1.0.0 → 2.0.0)
- **MINOR**: New features (1.0.0 → 1.1.0)
- **PATCH**: Bug fixes (1.0.0 → 1.0.1)

### Update Strategies

#### Optional Updates
- Set `force_update = false`
- Users can choose "Later"
- Recommended for feature updates

#### Force Updates
- Set `force_update = true`
- Users must update immediately
- Use for critical security fixes

## 🛠️ Troubleshooting

### Common Issues

**Update dialog not showing:**
- Check database connection
- Verify version format (x.y.z)
- Check Supabase RLS policies

**Download not working:**
- Verify APK URL is accessible
- Check file permissions
- Ensure URL is HTTPS

**Force update not working:**
- Verify `force_update = true` in database
- Check version comparison logic
- Test with different version numbers

### Debug Mode

Enable debug logging:

```dart
UpdateChecker.instance.logDeviceInfo();
print('Update stats: ${UpdateChecker.instance.getStats()}');
```

## 📞 Support

For issues with the update system:

1. Check debug logs
2. Verify database setup
3. Test network connectivity
4. Review Supabase configuration

## 📝 License

This update system is part of the SCP Connect application and follows the same licensing terms.
