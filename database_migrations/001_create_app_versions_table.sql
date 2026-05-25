-- Create app_versions table for in-app update system
-- This table stores information about available app versions

-- Drop table if it exists (for development)
DROP TABLE IF EXISTS app_versions;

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

-- Create index for faster queries
CREATE INDEX idx_app_versions_created_at ON app_versions(created_at DESC);
CREATE INDEX idx_app_versions_version ON app_versions(version);

-- Create trigger to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_app_versions_updated_at 
    BEFORE UPDATE ON app_versions 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();

-- Insert sample data (remove in production)
INSERT INTO app_versions (version, apk_url, force_update, changelog) VALUES
('1.0.0', 'https://hodttxfvnokwjpilgatu.supabase.co/storage/v1/object/public/SCP%20Connect/app-arm64-v8a-release.apk', false, 'Initial release with basic features'),
('1.0.1', 'https://hodttxfvnokwjpilgatu.supabase.co/storage/v1/object/public/SCP%20Connect/app-arm64-v8a-release.apk', false, 'Bug fixes and performance improvements'),
('1.1.0', 'https://hodttxfvnokwjpilgatu.supabase.co/storage/v1/object/public/SCP%20Connect/app-arm64-v8a-release.apk', false, 'New calendar and timetable features');

-- Create Row Level Security (RLS) policies
ALTER TABLE app_versions ENABLE ROW LEVEL SECURITY;

-- Allow all users to read app versions (for update checking)
CREATE POLICY "Allow read access to app versions" ON app_versions
    FOR SELECT USING (true);

-- Allow only authenticated users to insert/update app versions
CREATE POLICY "Allow insert access to app versions" ON app_versions
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Allow update access to app versions" ON app_versions
    FOR UPDATE USING (auth.role() = 'authenticated');

-- Allow admin to delete app versions
CREATE POLICY "Allow delete access to app versions" ON app_versions
    FOR DELETE USING (auth.role() = 'authenticated');
