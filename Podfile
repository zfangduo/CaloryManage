platform :ios, '15.0'
inhibit_all_warnings!
use_frameworks!

source 'https://cdn.cocoapods.org/'
source 'https://github.com/volcengine/volcengine-specs.git'

target 'CaloryManage' do
  
  pod 'Alamofire'
  pod 'SnapKit'
  pod 'KakaJSON'
  pod 'IQKeyboardManagerSwift'
  pod 'NVActivityIndicatorView'
  pod 'lottie-ios'
  pod 'JKSwiftExtension'
  pod 'RealmSwift'
  pod 'VisualEffectView'
  pod 'JXBanner'

  post_install do |installer|
    installer.pods_project.targets.each do |target|
      target.build_configurations.each do |config|
        config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'
      end
    end
  end

end
