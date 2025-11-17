#!/usr/bin/env python3
"""
Convert PNG logo to Windows ICO format
Requires: pip install pillow
"""

from PIL import Image
import os
import sys

def convert_png_to_ico(png_path, ico_path):
    """Convert PNG to ICO with multiple sizes"""
    
    print(f"📂 Loading image: {png_path}")
    
    try:
        # Load the PNG image
        logo = Image.open(png_path)
        
        # Convert to RGBA if needed
        if logo.mode != 'RGBA':
            logo = logo.convert('RGBA')
        
        print(f"✅ Image loaded: {logo.width}x{logo.height} pixels")
        
        # Make it square if needed
        if logo.width != logo.height:
            print("⚠️  Image is not square, making it square...")
            size = max(logo.width, logo.height)
            new_logo = Image.new('RGBA', (size, size), (0, 0, 0, 0))
            new_logo.paste(logo, ((size - logo.width) // 2, (size - logo.height) // 2))
            logo = new_logo
            print(f"✅ Image is now square: {logo.width}x{logo.height}")
        
        # Create multiple sizes for Windows
        sizes = [(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
        print(f"🔄 Creating {len(sizes)} icon sizes...")
        
        icons = []
        for size in sizes:
            print(f"   Creating {size[0]}x{size[1]}...")
            resized = logo.resize(size, Image.Resampling.LANCZOS)
            icons.append(resized)
        
        # Create directory if it doesn't exist
        os.makedirs(os.path.dirname(ico_path), exist_ok=True)
        
        # Save as ICO with all sizes
        print(f"💾 Saving ICO file: {ico_path}")
        icons[0].save(
            ico_path,
            format='ICO',
            sizes=sizes,
            append_images=icons[1:]
        )
        
        print("✅ Icon created successfully!")
        print(f"📁 Location: {ico_path}")
        print(f"📊 File size: {os.path.getsize(ico_path) / 1024:.1f} KB")
        print("\n🔄 Next steps:")
        print("   1. Run: flutter clean")
        print("   2. Run: flutter build windows")
        print("   3. Run: flutter run -d windows")
        
        return True
        
    except FileNotFoundError:
        print(f"❌ Error: File not found: {png_path}")
        return False
    except Exception as e:
        print(f"❌ Error: {e}")
        return False

def main():
    """Main function"""
    
    print("=" * 60)
    print("VoidLoop - Windows Icon Converter")
    print("=" * 60)
    print()
    
    # Check if Pillow is installed
    try:
        import PIL
        print(f"✅ Pillow version: {PIL.__version__}")
    except ImportError:
        print("❌ Error: Pillow is not installed")
        print("📦 Install it with: pip install pillow")
        sys.exit(1)
    
    # Paths
    png_path = "public/logo.png"
    ico_path = "windows/runner/resources/app_icon.ico"
    
    # Check if PNG exists
    if not os.path.exists(png_path):
        print(f"❌ Error: Logo not found at: {png_path}")
        print("📁 Please make sure your logo.png is in the public folder")
        sys.exit(1)
    
    # Backup existing icon if it exists
    if os.path.exists(ico_path):
        backup_path = ico_path + ".backup"
        print(f"💾 Backing up existing icon to: {backup_path}")
        try:
            import shutil
            shutil.copy2(ico_path, backup_path)
            print("✅ Backup created")
        except Exception as e:
            print(f"⚠️  Could not create backup: {e}")
    
    print()
    
    # Convert
    success = convert_png_to_ico(png_path, ico_path)
    
    print()
    print("=" * 60)
    
    if success:
        print("🎉 Success! Your Windows icon has been updated!")
        sys.exit(0)
    else:
        print("❌ Failed to convert icon")
        sys.exit(1)

if __name__ == "__main__":
    main()
